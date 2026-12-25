import IOBluetooth
import XCTest

/// Paired headphones as macOS sees them; the test decides when they answer. Counts the calls that
/// block their caller until the headphones answer or macOS gives up on them.
final class PagedDevice: IOBluetoothDevice {
    var linked = false
    private(set) var blockingPages = 0
    private(set) var targets: [NSObject] = []
    private(set) var serviceQueries = 0
    private(set) var closes = 0

    override func isConnected() -> Bool { linked }
    override func openConnection() -> IOReturn { blockingPages += 1; return kIOReturnError }
    override func openConnection(_ target: Any!) -> IOReturn {
        if let target = target as? NSObject { targets.append(target) }
        return kIOReturnSuccess
    }
    /// macOS only takes the request; the headphones go later (`drop`), or stay.
    override func closeConnection() -> IOReturn { closes += 1; return kIOReturnSuccess }
    override var name: String! { "WH-1000XM5" }
    /// Every device has its own: a page that a test leaves without an answer belongs to that test only.
    nonisolated(unsafe) private static var made = 0
    private lazy var number: Int = { Self.made += 1; return Self.made }()
    override var addressString: String! { String(format: "aa-bb-cc-dd-ee-%02x", number) }
    override var deviceClassMajor: BluetoothDeviceClassMajor { BluetoothDeviceClassMajor(kBluetoothDeviceClassMajorAudio) }
    override var deviceClassMinor: BluetoothDeviceClassMinor { 6 }
    var control: IOBluetoothSDPServiceRecord?
    private(set) var channelRequests = 0
    override func getServiceRecord(for uuid: IOBluetoothSDPUUID!) -> IOBluetoothSDPServiceRecord! { control }
    override func openRFCOMMChannelAsync(_ channel: AutoreleasingUnsafeMutablePointer<IOBluetoothRFCOMMChannel?>!,
                                         withChannelID id: BluetoothRFCOMMChannelID, delegate: Any!) -> IOReturn {
        channelRequests += 1
        return kIOReturnSuccess
    }
    override func performSDPQuery(_ target: Any!) -> IOReturn { serviceQueries += 1; return kIOReturnSuccess }
    private var disconnectObserver: (target: NSObject, selector: Selector)?
    override func register(forDisconnectNotification observer: Any!, selector: Selector!) -> IOBluetoothUserNotification! {
        disconnectObserver = (observer as? NSObject).map { ($0, selector) }
        return nil
    }

    /// The headphones are gone, and macOS says so.
    @MainActor func drop() async {
        linked = false
        guard let (target, selector) = disconnectObserver else { return }
        typealias Call = @convention(c) (AnyObject, Selector, AnyObject?, AnyObject) -> Void
        unsafeBitCast(target.method(for: selector), to: Call.self)(target, selector, nil, self)
        await withCheckedContinuation { done in DispatchQueue.main.async { done.resume() } }
    }

    /// macOS reports how a page ended (the last one unless told otherwise).
    @MainActor func answer(_ status: IOReturn, page: Int? = nil, file: StaticString = #filePath, line: UInt = #line) async {
        let page = page ?? targets.count - 1
        guard targets.indices.contains(page) else {
            return XCTFail("no page was started in the background", file: file, line: line)
        }
        let target = targets[page]
        let selector = NSSelectorFromString("connectionComplete:status:")
        typealias Call = @convention(c) (AnyObject, Selector, AnyObject, IOReturn) -> Void
        unsafeBitCast(target.method(for: selector), to: Call.self)(target, selector, self, status)
        await withCheckedContinuation { done in DispatchQueue.main.async { done.resume() } }
    }
}

/// The headphones' control service on RFCOMM channel 9.
final class ControlRecord: IOBluetoothSDPServiceRecord {
    override func getRFCOMMChannelID(_ id: UnsafeMutablePointer<BluetoothRFCOMMChannelID>!) -> IOReturn {
        id.pointee = 9
        return kIOReturnSuccess
    }
}

/// "Connect" with headphones that are switched off: the menu froze until macOS gave up on them.
@MainActor
final class BackgroundConnectTests: XCTestCase {
    private let notFound = "Kulaklığa bağlanılamadı. Açık ve yakında olduğundan emin olun."
    private var session: SonySession!
    private var clock: ManualScheduler!
    private var device: PagedDevice!
    private var hp: HeadphoneController { session.controller }

    override func setUp() async throws {
        session = SonySession()
        clock = ManualScheduler()
        device = PagedDevice()
        let clock = clock!, hp = hp
        let startTimer: AutoConnectJobs.StartTimer = { delay, body in
            var live = true
            clock.schedule(delay) { if live { body() } }
            return { live = false }
        }
        hp.connectJobs = AutoConnectJobs(startTimer: startTimer)
        hp.sonyLane.startTimer = startTimer
        hp.link.startTimer = startTimer
        LinkSettling.cameUp(device.address, at: .distantPast)
        hp.link.onEvent = { [weak hp] event in MainActor.assumeIsolated { hp?.handle(event) } }
    }

    override func tearDown() async throws { hp.link.close() }

    // MARK: Sony

    func testConnectingToSonyHeadphonesThatAreOffDoesNotBlockAndEndsWithAReason() async {
        hp.connectSony(device)
        XCTAssertEqual(device.blockingPages, 0, "the main thread waited for the headphones")
        XCTAssertEqual(device.targets.count, 1)
        XCTAssertEqual(hp.state, .connecting)
        await device.answer(IOReturn(4))                        // page timeout
        XCTAssertEqual(hp.state, .disconnected(notFound))
        XCTAssertEqual(hp.sonyFailedHandshakes, 0, "they are off: no handshake failed")
    }

    func testAPageWithoutAnyAnswerEndsToo() {
        hp.connectSony(device)
        clock.advance(HeadphoneController.pageTimeout - 1)
        XCTAssertEqual(hp.state, .connecting, "the 8 s of the handshake do not run yet")
        clock.advance(1)
        XCTAssertEqual(hp.state, .disconnected(notFound))
        clock.advance(120)
        XCTAssertEqual(device.targets.count, 1, "not repeated: they are picked up when they connect")
    }

    func testTheHandshakeGetsItsTimeAfterTheHeadphonesAnswered() async {
        hp.connectSony(device)
        clock.advance(10)
        device.linked = true
        await device.answer(kIOReturnSuccess)
        clock.advance(LinkSettling.time)
        clock.advance(7.9)
        XCTAssertEqual(hp.state, .connecting)
        clock.advance(0.1)
        XCTAssertEqual(hp.state, .disconnected("Kulaklık kontrol kanalı yanıt vermedi."))
    }

    /// 1.8 (42) asked for the control channel 7 ms after the page: macOS never answered, and refused all later requests.
    func testTheControlChannelWaitsUntilMacOSIsDoneConnecting() async {
        hp.connectSony(device)
        device.linked = true
        await device.answer(kIOReturnSuccess)
        clock.advance(LinkSettling.time - 0.1)
        XCTAssertEqual(device.serviceQueries, 0, "macOS is still setting up the sound")
        XCTAssertTrue(hp.link.isSettling)
        clock.advance(0.1)
        XCTAssertEqual(device.serviceQueries, 1)
        XCTAssertFalse(hp.link.isSettling)
    }

    func testConnectRightAfterTheHeadphonesConnectedByThemselvesWaitsToo() {
        device.linked = true
        LinkSettling.cameUp(device.address)
        hp.connectSony(device)
        XCTAssertEqual(device.serviceQueries, 0)
        clock.advance(LinkSettling.time)
        XCTAssertEqual(device.serviceQueries, 1)
    }

    func testHeadphonesThatHaveBeenConnectedForAWhileAreAskedAtOnce() {
        device.linked = true
        hp.connectSony(device)
        XCTAssertEqual(device.serviceQueries, 1)
    }

    func testCancelWhileMacOSIsStillConnectingAsksForNothing() async {
        hp.connectSony(device)
        device.linked = true
        await device.answer(kIOReturnSuccess)
        hp.disconnect()
        clock.advance(60)
        XCTAssertEqual(device.serviceQueries, 0)
        XCTAssertEqual(hp.state, .disconnected("Bağlantı kesildi."))
    }

    /// A request that macOS never answered blocks all others until the headphones disconnect.
    func testConnectRenewsTheConnectionAfterARequestWithoutAnyAnswer() async {
        device.linked = true
        device.control = ControlRecord()
        hp.connectSony(device)
        XCTAssertEqual(device.channelRequests, 1)
        hp.connect(device)
        XCTAssertEqual(device.closes, 0, "the attempt is still running")
        clock.advance(8)
        XCTAssertEqual(hp.state, .disconnected("Kulaklık kontrol kanalı yanıt vermedi."))
        clock.advance(5)
        XCTAssertEqual(device.channelRequests, 2, "repeated by itself")
        clock.advance(8)
        XCTAssertEqual(device.closes, 0, "the sound is not interrupted without being asked")

        hp.connect(device)                                      // "Connect to WH-1000XM5"
        XCTAssertEqual(device.closes, 1)
        XCTAssertEqual(hp.state, .connecting)
        XCTAssertEqual(device.channelRequests, 2, "1.8 (44) asked again before the headphones were gone")
        XCTAssertEqual(device.targets.count, 0)
        clock.advance(0.6)
        await device.drop()
        XCTAssertEqual(hp.state, .connecting, "this end was wanted")
        clock.advance(RFCOMMLink.pageGap)
        XCTAssertEqual(device.targets.count, 1, "one press is enough")
        device.linked = true
        await device.answer(kIOReturnSuccess)
        clock.advance(LinkSettling.time)
        XCTAssertEqual(device.channelRequests, 3)
        XCTAssertEqual(device.closes, 1)
        XCTAssertFalse(hp.link.needsNewConnection(to: device), "this is the new connection")
    }

    /// Headphones that macOS refuses to reach until they disconnect.
    private func loseARequest() {
        device.linked = true
        device.control = ControlRecord()
        hp.connectSony(device)
        clock.advance(8)
        XCTAssertTrue(hp.link.needsNewConnection(to: device))
        XCTAssertEqual(device.channelRequests, 1)
    }

    /// Seen on 25 December 2026: the first request ended the sound but not the connection.
    func testHeadphonesThatStayConnectedAreDisconnectedOnceMore() async {
        loseARequest()
        hp.connect(device)
        clock.advance(RFCOMMLink.disconnectTime)
        XCTAssertEqual(device.closes, 2)
        await device.drop()
        clock.advance(RFCOMMLink.pageGap)
        XCTAssertEqual(device.targets.count, 1)
        XCTAssertEqual(device.channelRequests, 1)
        XCTAssertEqual(hp.state, .connecting)
    }

    func testHeadphonesThatNeverDisconnectEndTheAttemptWithAReason() {
        loseARequest()
        hp.connect(device)
        clock.advance(RFCOMMLink.disconnectTime)
        clock.advance(RFCOMMLink.disconnectTime)
        XCTAssertEqual(device.closes, 2)
        XCTAssertEqual(device.targets.count, 0)
        XCTAssertEqual(device.channelRequests, 1)
        XCTAssertEqual(hp.state, .disconnected("Kulaklık kontrol kanalı yanıt vermedi."))
        XCTAssertFalse(hp.link.isPaging)
        XCTAssertTrue(hp.link.needsNewConnection(to: device), "the next press tries it again")
    }

    func testAnEndWithoutANotificationIsNoticedToo() {
        loseARequest()
        hp.connect(device)
        device.linked = false
        clock.advance(RFCOMMLink.disconnectTime)
        XCTAssertEqual(device.closes, 1)
        clock.advance(RFCOMMLink.pageGap)
        XCTAssertEqual(device.targets.count, 1)
    }

    func testHeadphonesThatComeBackByThemselvesAreNotPaged() async {
        loseARequest()
        hp.connect(device)
        await device.drop()
        device.linked = true
        clock.advance(RFCOMMLink.pageGap)
        XCTAssertEqual(device.targets.count, 0)
        XCTAssertTrue(hp.link.isSettling)
        clock.advance(LinkSettling.time)
        XCTAssertEqual(device.channelRequests, 2)
    }

    func testTheRenewedConnectionGetsTheWholePageTime() async {
        loseARequest()
        hp.connect(device)
        clock.advance(RFCOMMLink.disconnectTime)
        clock.advance(RFCOMMLink.disconnectTime - 0.1)
        await device.drop()
        clock.advance(RFCOMMLink.pageGap)
        clock.advance(HeadphoneController.pageTimeout - 1)
        XCTAssertEqual(hp.state, .connecting)
        clock.advance(2)
        XCTAssertEqual(hp.state, .disconnected(notFound))
    }

    func testCancelWhileTheOldConnectionEndsOpensNoNewOne() async {
        loseARequest()
        hp.connect(device)
        hp.disconnect()
        await device.drop()
        clock.advance(60)
        XCTAssertEqual(device.targets.count, 0)
        XCTAssertEqual(device.closes, 1)
        XCTAssertEqual(hp.state, .disconnected("Bağlantı kesildi."))
    }

    func testARefusedRequestDoesNotRenewTheConnection() {
        device.linked = true
        device.control = ControlRecord()
        hp.connectSony(device)
        hp.link.channelOpened(session: hp.link.session, success: false, status: kIOReturnError)
        hp.connect(device)
        XCTAssertEqual(device.closes, 0, "macOS answered: the headphones or the phone app said no")
    }

    func testHeadphonesThatConnectByThemselvesDuringThePageAreUsed() async {
        hp.connectSony(device)
        device.linked = true
        await device.answer(kIOReturnError)
        XCTAssertEqual(hp.state, .connecting, "the control channel comes next")
    }

    func testCancelDuringThePageStaysCancelled() async {
        hp.connectSony(device)
        hp.disconnect()
        XCTAssertEqual(hp.state, .disconnected("Bağlantı kesildi."))
        await device.answer(IOReturn(4))
        XCTAssertEqual(hp.state, .disconnected("Bağlantı kesildi."))
        hp.connectSony(device)
        await device.answer(IOReturn(4), page: 0)               // the cancelled page says nothing about this one
        XCTAssertEqual(hp.state, .connecting)
        clock.advance(HeadphoneController.pageTimeout)
        XCTAssertEqual(hp.state, .disconnected(notFound))
    }

    /// macOS can answer a cancelled page late, when the next attempt already looks for the headphones.
    func testACancelledPageThatEndsLateDoesNotEndTheNextAttempt() async {
        hp.connectSony(device)
        hp.disconnect()
        hp.connectSony(device)
        await device.answer(IOReturn(4), page: 0)
        XCTAssertEqual(hp.state, .connecting)
        clock.advance(HeadphoneController.pageTimeout)
        XCTAssertEqual(hp.state, .disconnected(notFound), "the attempt still ends")
    }

    /// Shortcuts wait for the connection: the time macOS looks for the headphones comes on top.
    func testShortcutsKeepWaitingWhileMacOSLooksForTheHeadphones() async throws {
        hp.connectSony(device)
        let hp = hp
        var ended = false
        let wait = Task { @MainActor in
            let connected = await hp.waitUntilConnected(0.3)
            ended = true
            return connected
        }
        try await Task.sleep(nanoseconds: 1_000_000_000)
        XCTAssertFalse(ended, "macOS still looks for them")
        await device.answer(IOReturn(4))
        let connected = await wait.value
        XCTAssertFalse(connected)
    }

    /// The menu says that it connects and offers "Cancel"; afterwards it says why the attempt ended.
    func testTheMenuShowsTheAttemptAndWhyItEnded() throws {
        let views = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Sources/Views.swift")
        let text = try String(contentsOf: views, encoding: .utf8)
        let menu = try XCTUnwrap(text.range(of: "struct MenuBarView").map { String(text[$0.lowerBound...]) })
        for part in [#"hp\.state == \.connecting \{[^}]*ProgressView\(\)[^}]*Button\("Vazgeç"\) \{ hp\.disconnect\(\) \}"#,
                     #"case \.disconnected\(let reason\?\) = hp\.state \{\s*Text\(verbatim: reason\)"#] {
            XCTAssertNotNil(menu.range(of: part, options: .regularExpression), part)
        }
    }

    // MARK: Other headphones

    private func generic(_ host: FakeHost) -> GenericBluetoothAdapter {
        let clock = clock!
        return GenericBluetoothAdapter(device: device, identity: DeviceIdentity(name: "Acme Buds", address: "AA:BB:CC:DD:EE:42", isAudio: true),
                                       host: host, routing: FakeRouting(), battery: FakeBattery(),
                                       schedule: { clock.schedule($0, $1) }, now: { clock.now })
    }

    func testConnectingToOtherHeadphonesThatAreOffDoesNotBlockAndEndsWithAReason() async {
        for start in [{ $0.connect() }, { $0.pullToMac() }] as [(GenericBluetoothAdapter) -> Void] {
            let host = FakeHost(), adapter = generic(host), pages = device.targets.count
            start(adapter)
            XCTAssertEqual(device.blockingPages, 0, "the main thread waited for the headphones")
            XCTAssertEqual(device.targets.count, pages + 1)
            XCTAssertEqual(host.states, [.connecting])
            await device.answer(IOReturn(4))
            XCTAssertEqual(host.states, [.connecting, .disconnected(notFound)])
            for _ in 0..<40 { clock.advance(0.5) }
            XCTAssertEqual(host.states.count, 2, "one attempt, one result")
        }
    }

    func testAnOldPageDoesNotEndTheNextAttempt() async {
        let host = FakeHost(), adapter = generic(host)
        adapter.connect()
        adapter.disconnect()
        adapter.connect()
        await device.answer(IOReturn(4), page: 0)
        XCTAssertEqual(host.states.last, .connecting)
        device.linked = true
        await device.answer(kIOReturnSuccess)
        clock.advance(0.5)
        XCTAssertEqual(host.states.last, .connected)
        adapter.deactivate()
    }
}
