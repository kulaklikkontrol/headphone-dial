import XCTest

/// Notification order around automatic connections: a generic headphone
/// notification must never drop a pending Sony reconnect.
@MainActor
final class ReconnectOrderTests: XCTestCase {
    var clock: ManualScheduler!
    var session: SonySession!
    var hp: HeadphoneController { session.controller }
    var sonyConnects = 0
    var genericConnects = 0

    override func setUp() async throws {
        clock = ManualScheduler()
        session = SonySession()
        let clock = clock!
        let startTimer: AutoConnectJobs.StartTimer = { delay, body in
            var live = true
            clock.schedule(delay) { if live { body() } }
            return { live = false }
        }
        hp.connectJobs = AutoConnectJobs(startTimer: startTimer)
        hp.sonyLane.startTimer = startTimer
        sonyConnects = 0
        genericConnects = 0
    }

    private func sonyAppears() { hp.sonyHeadsetAppeared(name: "WH-1000XM5") { [unowned self] in sonyConnects += 1 } }
    private func genericAppears(same: Bool = false) {
        hp.genericHeadsetAppeared(name: "Acme Buds", sameAsSelected: same) { [unowned self] in genericConnects += 1 }
    }
    private func channelDrops() {
        hp.state = .disconnected("RFCOMM lost")
        hp.scheduleSonyReconnect(stillConnected: { true }) { [unowned self] in sonyConnects += 1 }
    }

    func testGenericNotificationKeepsPendingSonyHeadsetConnect() {
        hp.state = .disconnected("")
        sonyAppears()
        clock.advance(0.5)
        genericAppears()
        XCTAssertTrue(hp.connectJobs.isPending(.sony))
        XCTAssertFalse(hp.connectJobs.isPending(.generic))
        clock.advance(1.5)
        XCTAssertEqual(genericConnects, 0)
        XCTAssertEqual(sonyConnects, 0)
        clock.advance(0.5)
        XCTAssertEqual(sonyConnects, 1, "Sony connects 2.5 s after its notification")
        clock.advance(10)
        XCTAssertEqual(genericConnects, 0)
        XCTAssertTrue(hp.logLines.contains { $0.contains("bekleyen Sony bağlantısı korunuyor") })
    }

    /// Given to the phone in the evening, switched on next to the Mac in the morning.
    func testSonyHeadphonesLeftToThePhoneAreUsedAgainWhenTheyComeBack() {
        defer {
            UniversalHandoffClock.shared.releasedAt = .distantPast
            UniversalHandoffClock.shared.releasedToPhone = false
        }
        session.connect()
        hp.releaseToPhone()
        XCTAssertTrue(hp.userDisconnected)
        sonyAppears()
        clock.advance(3)
        XCTAssertEqual(sonyConnects, 0, "not straight back")
        UniversalHandoffClock.shared.releasedAt = Date().addingTimeInterval(-UniversalHandoffClock.releaseGrace - 1)
        sonyAppears()
        clock.advance(3)
        XCTAssertEqual(sonyConnects, 1)

        hp.state = .connected
        hp.disconnect()
        UniversalHandoffClock.shared.releasedAt = .distantPast
        sonyAppears()
        clock.advance(3)
        XCTAssertEqual(sonyConnects, 1, "\"Disconnect\" means stay away")
    }

    func testGenericNotificationKeepsPendingSonyChannelReconnect() {
        channelDrops()
        clock.advance(1)
        genericAppears()
        genericAppears(same: true)
        clock.advance(3.9)
        XCTAssertEqual(sonyConnects, 0)
        XCTAssertEqual(genericConnects, 0)
        clock.advance(0.1)
        XCTAssertEqual(sonyConnects, 1, "Sony reconnects 5 s after the channel dropped")
        XCTAssertEqual(genericConnects, 0)
    }

    func testSonyNotificationReplacesPendingGenericConnect() {
        hp.state = .disconnected("")
        genericAppears()
        clock.advance(1)
        sonyAppears()
        XCTAssertFalse(hp.connectJobs.isPending(.generic))
        clock.advance(5)
        XCTAssertEqual(genericConnects, 0)
        XCTAssertEqual(sonyConnects, 1)
    }

    func testGenericConnectRunsWhenNoSonyJobIsPending() {
        hp.state = .disconnected("")
        genericAppears()
        clock.advance(1.4)
        XCTAssertEqual(genericConnects, 0)
        clock.advance(0.1)
        XCTAssertEqual(genericConnects, 1)
        // After the generic job ran, a later Sony notification still schedules normally.
        sonyAppears()
        clock.advance(2.5)
        XCTAssertEqual(sonyConnects, 1)
    }

    func testSecondSonyNotificationRestartsItsOwnTimer() {
        hp.state = .disconnected("")
        sonyAppears()
        clock.advance(2)
        sonyAppears()
        clock.advance(2)
        XCTAssertEqual(sonyConnects, 0)
        clock.advance(0.5)
        XCTAssertEqual(sonyConnects, 1, "One connect, from the latest notification")
    }

    func testUserDisconnectCancelsEveryPendingJob() {
        channelDrops()
        hp.disconnectSony()
        genericAppears()
        XCTAssertTrue(hp.connectJobs.isPending(.generic))
        hp.disconnectSony()
        clock.advance(10)
        XCTAssertEqual(sonyConnects, 0)
        XCTAssertEqual(genericConnects, 0)
    }

    func testSonyReconnectSkipsWhenAlreadyReconnected() {
        channelDrops()
        hp.state = .connected
        clock.advance(5)
        XCTAssertEqual(sonyConnects, 0)
    }

    func testConnectedSonySessionIgnoresBothNotifications() {
        hp.state = .connected
        sonyAppears()
        genericAppears()
        XCTAssertFalse(hp.connectJobs.isPending(.sony))
        XCTAssertFalse(hp.connectJobs.isPending(.generic))
    }

    func testOutOfRangeSkipsRetryAndReturningNotificationReconnects() {
        hp.state = .disconnected("Bluetooth lost")
        var inRange = false
        hp.scheduleSonyReconnect(stillConnected: { inRange }) { [unowned self] in sonyConnects += 1 }
        clock.advance(5)
        XCTAssertEqual(sonyConnects, 0)
        inRange = true
        sonyAppears()
        clock.advance(2.5)
        XCTAssertEqual(sonyConnects, 1)
    }

    func testPowerCycleReplacesPendingChannelRetry() {
        channelDrops()
        clock.advance(1)
        sonyAppears()
        clock.advance(2.5)
        XCTAssertEqual(sonyConnects, 1)
        clock.advance(5)
        XCTAssertEqual(sonyConnects, 1)
    }

    func testWakeClearsStaleControlSessionBeforeReconnect() {
        session.connect()
        session.device([0x23, 0, 0x64, 0])
        XCTAssertEqual(hp.battery, 100)
        hp.invalidateSonyAfterWake()
        XCTAssertEqual(hp.state, .disconnected("Kulaklık bağlantısı kesildi."))
        XCTAssertNil(hp.battery)
        sonyAppears()
        clock.advance(2.5)
        XCTAssertEqual(sonyConnects, 1)
    }

    func testSilentIdleChannelRecoversAfterOneUnansweredSetting() {
        session.connect()
        session.device([0x23, 0x00, 0x27, 0x00], sequence: 1)   // battery answered: no repeats
        session.clear()
        hp.setDsee(true)
        XCTAssertEqual(session.payloads, [[0xe8, 0x01, 0x01]])

        clock.advance(1.5)
        XCTAssertEqual(session.payloads.last, [0x04, 0x02])
        clock.advance(1.5)
        XCTAssertEqual(hp.state, .connected)
        clock.advance(1.5)

        XCTAssertEqual(hp.state, .disconnected("Kulaklık kontrol kanalı yanıt vermedi."))
        XCTAssertEqual(session.payloads, [[0xe8, 0x01, 0x01], [0x04, 0x02], [0x04, 0x02]])
    }

    func testAcknowledgedIdleProbeKeepsConnectionWithoutReplayingSetting() {
        session.connect()
        session.device([0x23, 0x00, 0x27, 0x00], sequence: 1)   // battery answered: no repeats
        session.clear()
        hp.setDsee(true)
        clock.advance(1.5)
        let probe = session.commands.last
        XCTAssertEqual(probe?.payload, [0x04, 0x02])
        if let probe { session.device([], kind: .ack, sequence: 1 - probe.sequence) }

        clock.advance(10)

        XCTAssertEqual(hp.state, .connected)
        XCTAssertEqual(session.payloads, [[0xe8, 0x01, 0x01], [0x04, 0x02]])
    }

    func testPlaybackPullPollsUntilTheMacJoinsWithoutAListNotification() {
        session.connect()
        session.device([0x23, 0x00, 0x27, 0x00], sequence: 1)   // battery answered: no repeats
        session.clear()
        let mac = "AA:BB:CC:DD:EE:01"
        hp.hostAddress = mac
        hp.playOnMac()

        let address = Array(mac.utf8)
        let list: [UInt8] = [0x37, 0x02, 0x01] + address
        let disconnected = list + [0, 0xff, 0xff, 0xff, 0, 0]
        session.acknowledge()
        session.device(disconnected, kind: .secondary)
        session.drain()
        XCTAssertEqual(session.payloads, [[0x36, 0x02], [0x3c, 0x02, 0x01] + address, [0x36, 0x02]])

        // The first reply after the connect request still has no audio slot for the Mac.
        session.device(disconnected, kind: .secondary)
        hp.playOnMac()
        XCTAssertEqual(session.payloads.count, 3)
        clock.advance(1)
        session.drain()
        XCTAssertEqual(session.payloads.count, 4)
        XCTAssertEqual(session.payloads.last, [0x36, 0x02])
        session.device(disconnected, kind: .secondary)
        clock.advance(1)
        session.drain()
        XCTAssertEqual(session.payloads.count, 5)
        XCTAssertEqual(session.payloads.last, [0x36, 0x02])

        // Only a later solicited reply confirms the Mac can receive audio.
        let connected = list + [1, 0xff, 0xff, 0xff, 0, 2]
        session.device(connected, kind: .secondary)
        session.drain()
        XCTAssertEqual(session.payloads.count, 6)
        XCTAssertEqual(session.payloads.last, [0x3c, 0x01] + address)
        clock.advance(10)
        session.drain()
        XCTAssertEqual(session.payloads.count, 6)
    }

    private func deviceList(mac: String, macState: [UInt8], phonePlays: Bool) -> [UInt8] {
        [0x37, 0x02, 0x02] + Array(mac.utf8) + macState + Array("AA:BB:CC:DD:EE:02".utf8)
            + [2, 0xff, 0xff, 0xff, 0] + [phonePlays ? 2 : 1]
    }

    /// The control channel was busy, the app gave up; hours later the headphones connect while the phone plays.
    func testAnOldPlaybackPullDoesNotTakeTheSoundLater() {
        let mac = "AA:BB:CC:DD:EE:01"
        session.connect()
        session.device([0x23, 0x00, 0x27, 0x00], sequence: 1)
        session.clear()
        hp.hostAddress = mac
        hp.playOnMac()                                                  // waits for the device list
        session.drain()
        hp.playbackPullRequestedAt = Date().addingTimeInterval(-HeadphoneController.playbackPullLifetime - 1)
        session.clear()
        session.device(deviceList(mac: mac, macState: [1, 0xff, 0xff, 0xff, 0], phonePlays: true), kind: .secondary)
        session.drain()
        XCTAssertEqual(session.payloads, [])
        XCTAssertEqual(hp.pairedDevices.count, 2)

        session.device(deviceList(mac: mac, macState: [1, 0xff, 0xff, 0xff, 0], phonePlays: true), kind: .secondary)
        session.drain()
        XCTAssertEqual(session.payloads, [], "forgotten, not only postponed")
    }

    func testLeavingToThePhoneEndsAPlaybackPull() {
        let mac = "AA:BB:CC:DD:EE:01"
        session.connect()
        session.device([0x23, 0x00, 0x27, 0x00], sequence: 1)
        hp.hostAddress = mac
        session.device(deviceList(mac: mac, macState: [0, 0xff, 0xff, 0xff, 0], phonePlays: true), kind: .secondary)
        session.drain()
        XCTAssertEqual(hp.pairedDevices.count, 2)
        session.clear()
        hp.playOnMac()                                                  // the Mac's slot is not there yet
        session.drain()
        XCTAssertEqual(session.payloads.count, 2)
        hp.releaseToPhone()
        session.drain()
        session.clear()
        for _ in 0..<10 { clock.advance(1); session.drain() }
        XCTAssertEqual(session.payloads, [], "no more polls")
        UniversalHandoffClock.shared.releasedAt = .distantPast
        UniversalHandoffClock.shared.releasedToPhone = false
    }

    func testPlaybackPullStopsPollingWhenTheMacNeverJoins() {
        session.connect()
        session.device([0x23, 0x00, 0x27, 0x00], sequence: 1)   // battery answered: no repeats
        session.clear()
        let mac = "AA:BB:CC:DD:EE:01"
        let address = Array(mac.utf8)
        hp.hostAddress = mac
        session.device([0x37, 0x02, 0x01] + address + [0, 0xff, 0xff, 0xff, 0, 0], kind: .secondary)
        hp.playOnMac()
        session.drain()

        for _ in 0..<8 {
            clock.advance(1)
            session.drain()
        }
        clock.advance(10)
        session.drain()
        XCTAssertEqual(session.payloads, [[0x3c, 0x02, 0x01] + address] + Array(repeating: [0x36, 0x02], count: 9))

        hp.playOnMac()
        session.drain()
        XCTAssertEqual(session.payloads.suffix(2), [[0x3c, 0x02, 0x01] + address, [0x36, 0x02]])
    }

    func testRetryDropsWhenAnotherAdapterTakesOver() {
        channelDrops()
        let device = FakeDevice()
        let adapter = GenericBluetoothAdapter(
            device: device, identity: DeviceIdentity(name: "Acme Buds", address: device.address, isAudio: true),
            host: hp, routing: FakeRouting(), battery: FakeBattery(), schedule: { _, body in body() }, now: Date.init
        )
        hp.use(adapter)
        clock.advance(5)
        XCTAssertEqual(sonyConnects, 0)
    }

    func testDemoCancelsPendingJobs() {
        channelDrops()
        hp.startDemo()
        clock.advance(10)
        XCTAssertEqual(sonyConnects, 0)
        hp.isDemo = false   // stopDemo() would scan paired Bluetooth devices
    }
}

/// Late IOBluetooth answers from a Sony session the app already left.
@MainActor
final class LateSonyEventTests: XCTestCase {
    var link: RFCOMMLink!
    var events: [String] = []

    override func setUp() async throws {
        link = RFCOMMLink()
        events = []
        link.onEvent = { [unowned self] e in
            switch e {
            case .linkUp: events.append("linkUp")
            case .unreachable: events.append("unreachable")
            case .opened: events.append("opened")
            case .closed(let r): events.append("closed:\(r ?? "-")")
            case .data(let b): events.append("data:\(b.hex)")
            case .log: break
            }
        }
    }

    func testLateSDPAnswerOpensNothing() {
        let old = link.beginSession()
        link.close()                                   // user switched to other headphones
        link.sdpCompleted(session: old)
        XCTAssertEqual(link.openAttempts, 0)
        XCTAssertTrue(events.isEmpty)
        link.sdpCompleted(session: nil)                // no query in flight
        XCTAssertEqual(link.openAttempts, 0)
    }

    func testLateOpenDataAndCloseAreIgnored() {
        let old = link.beginSession()
        link.close()
        link.channelOpened(session: old, success: true)
        link.channelData(session: old, [0x3E, 0x0C])
        link.channelClosed(session: old)
        link.channelOpened(session: old, success: false, status: -1)
        XCTAssertTrue(events.isEmpty)
    }

    func testCurrentSessionStillDelivers() {
        let s = link.beginSession()
        link.channelOpened(session: s, success: true)
        link.channelData(session: s, [0x01, 0x02])
        link.channelClosed(session: s, isCurrentChannel: false)   // some other channel
        link.channelClosed(session: s)
        XCTAssertEqual(events, ["opened", "data:01 02", "closed:-"])
    }

    func testSonyThenGenericThenSony() {
        let first = link.beginSession()
        link.channelOpened(session: first, success: true)
        link.close()                                   // → generic headphones
        let second = link.beginSession()               // → back to Sony
        link.channelData(session: first, [0xAA])
        link.channelClosed(session: first)
        link.channelOpened(session: first, success: true)
        link.channelOpened(session: second, success: true)
        link.channelData(session: second, [0xBB])
        XCTAssertEqual(events, ["opened", "opened", "data:bb"])
    }

    /// End to end: a late open/init answer after switching to the generic adapter leaves the
    /// generic session alone and sends no Sony frames.
    func testControllerIgnoresLateSonyEventsAfterSwitchingToGeneric() {
        let f = SonySession()
        let hp = f.controller
        hp.link.onEvent = { hp.handle($0) }
        let old = hp.link.beginSession()
        hp.state = .connecting
        hp.link.close()
        let device = FakeDevice()
        device.isConnectedNow = true
        let g = GenericBluetoothAdapter(device: device,
                                        identity: DeviceIdentity(name: "Acme Buds", address: device.address, isAudio: true),
                                        host: hp, routing: FakeRouting(), battery: FakeBattery(),
                                        schedule: { _, body in body() }, now: Date.init)
        hp.use(g)
        g.connect()
        XCTAssertEqual(hp.state, .connected)
        f.clear()

        // Through the link: dropped by session ID.
        hp.link.channelOpened(session: old, success: true)
        hp.link.channelData(session: old, SonyFrame(kind: .primary, sequence: 0, payload: [0x01, 0, 0, 0, 0]).encoded()!)
        hp.link.channelClosed(session: old)
        // Straight into the controller: dropped because Sony is no longer the active adapter.
        hp.handle(.opened)
        f.device([0x01, 0, 0, 0, 0])
        XCTAssertTrue(f.written.isEmpty)
        XCTAssertTrue(hp.activeAdapter === g)
        XCTAssertEqual(hp.adapterKind, .generic)
        XCTAssertEqual(hp.state, .connected)
        XCTAssertEqual(hp.deviceName, "Acme Buds")
    }
}
