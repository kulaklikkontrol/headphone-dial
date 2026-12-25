import XCTest
import CoreAudio

// MARK: - Fakes

@MainActor
final class FakeDevice: BluetoothDeviceHandle {
    var displayName = "Acme Buds"
    var address = "11:22:33:44:55:66"
    var isConnectedNow = false
    /// When set, `open()` "succeeds" and the device reports connected after this many polls.
    var connectsAfterPolls: Int? = 0
    var openResult = true
    private(set) var opens = 0
    private(set) var closes = 0
    /// macOS gives up on the page of the last `openInBackground` (run by the test).
    private(set) var giveUp: (@MainActor () -> Void)?

    func openInBackground(failed: @escaping @MainActor () -> Void) -> Bool {
        opens += 1
        giveUp = failed
        if openResult, connectsAfterPolls == 0 { isConnectedNow = true }
        return openResult
    }
    func close() -> Bool {
        closes += 1
        isConnectedNow = false
        return true
    }
}

@MainActor
final class FakeRouting: AudioRouting {
    /// The headphones' CoreAudio device once "published".
    var headphoneOutput: AudioObjectID?
    var current: AudioObjectID? = 1          // built-in speakers
    private(set) var setCalls: [AudioObjectID] = []

    func outputDevice(name: String, address: String) -> AudioObjectID? { headphoneOutput }
    func defaultOutput() -> AudioObjectID? { current }
    func setDefaultOutput(_ device: AudioObjectID) -> Bool {
        setCalls.append(device)
        current = device
        return true
    }
}

@MainActor
final class FakeBattery: BatterySource {
    var levels: BatteryLevels?
    private(set) var reads = 0
    func read(address: String, completion: @escaping @MainActor (BatteryLevels?) -> Void) {
        reads += 1
        completion(levels)
    }
}

@MainActor
final class FakeHost: AdapterHost {
    private(set) var states: [HeadphoneController.ConnectionState] = []
    private(set) var batteries: [BatteryLevels] = []
    private(set) var logs: [String] = []
    func adapter(_ adapter: HeadphoneAdapter, didChange state: HeadphoneController.ConnectionState) { states.append(state) }
    func adapter(_ adapter: HeadphoneAdapter, didUpdateBattery battery: BatteryLevels) { batteries.append(battery) }
    func adapterLog(_ line: String) { logs.append(line) }
}

/// Manual clock + scheduler: `tick()` advances time by one poll and runs what was due.
@MainActor
final class ManualScheduler {
    var now = Date(timeIntervalSince1970: 1_000_000)
    private var pending: [(at: Date, body: @MainActor () -> Void)] = []
    var pendingCount: Int { pending.count }

    func schedule(_ delay: TimeInterval, _ body: @escaping @MainActor () -> Void) {
        pending.append((now.addingTimeInterval(delay), body))
    }

    func advance(_ seconds: TimeInterval) {
        now = now.addingTimeInterval(seconds)
        while let i = pending.firstIndex(where: { $0.at <= now }) {
            let job = pending.remove(at: i)
            job.body()
        }
    }
}

// MARK: - Tests

@MainActor
final class GenericAdapterTests: XCTestCase {
    var device: FakeDevice!
    var routing: FakeRouting!
    var battery: FakeBattery!
    var host: FakeHost!
    var clock: ManualScheduler!

    override func setUp() async throws {
        device = FakeDevice()
        routing = FakeRouting()
        battery = FakeBattery()
        host = FakeHost()
        clock = ManualScheduler()
    }

    func makeAdapter() -> GenericBluetoothAdapter {
        let clock = clock!
        return GenericBluetoothAdapter(
            device: device, identity: identity(), host: host, routing: routing, battery: battery,
            schedule: { delay, body in clock.schedule(delay, body) }, now: { clock.now })
    }

    func identity(name: String = "Acme Buds", services: Set<String> = [KnownService.audioSink],
                  isAudio: Bool = true, vendor: UInt16? = nil) -> DeviceIdentity {
        DeviceIdentity(name: name, address: "11:22:33:44:55:66", vendorID: vendor, productID: nil,
                       serviceUUIDs: services, isAudio: isAudio)
    }

    // MARK: Capabilities

    func testGenericAdapterOffersBasicControlsOnly() {
        let a = makeAdapter()
        XCTAssertEqual(a.capabilities, .basic)
        XCTAssertEqual(a.controlLevel, .basic)
        XCTAssertEqual(a.kind, .generic)
        XCTAssertTrue(a.capabilities.isDisjoint(with: .deviceControl))
        for c: HeadphoneCapabilities in [.connection, .playOnMac, .autoSwitch, .battery] {
            XCTAssertTrue(a.capabilities.contains(c))
        }
    }

    func testControlLevelFollowsCapabilities() {
        XCTAssertEqual(HeadphoneCapabilities.basic.controlLevel, .basic)
        XCTAssertEqual(HeadphoneCapabilities.full.controlLevel, .full)
        XCTAssertEqual(HeadphoneCapabilities([.connection, .battery]).controlLevel, .basic)
        XCTAssertEqual(HeadphoneCapabilities([.connection, .noiseControl]).controlLevel, .full)
        XCTAssertEqual(HeadphoneCapabilities.full, HeadphoneCapabilities.basic.union(.deviceControl))
    }

    func testVisibleTabsFollowCapabilities() {
        XCTAssertEqual(MainTab.visible(for: .full), MainTab.allCases.filter { $0 != .device })
        XCTAssertEqual(MainTab.visible(for: .basic), [.sound, .device, .stats, .settings])
    }

    // MARK: Registry

    func testRegistryPicksSonyForSonyDevices() {
        let sony = identity(name: "WH-1000XM5", services: SonyControlService.identifiers)
        XCTAssertEqual(AdapterRegistry.kind(for: sony, sonyEnabled: true), .sony)
        XCTAssertEqual(AdapterRegistry.kind(for: sony, sonyEnabled: false), .generic)
        XCTAssertEqual(AdapterRegistry.kind(for: identity(name: "WH-1000XM5"), sonyEnabled: true), .sony)
        XCTAssertEqual(AdapterRegistry.kind(for: identity(name: "Kulaklığım",
                                                         services: SonyControlService.identifiers)), .sony)
    }

    func testRegistryPicksGenericForOtherAudioDevices() {
        XCTAssertEqual(AdapterRegistry.kind(for: identity(name: "Acme Buds")), .generic)
        XCTAssertEqual(AdapterRegistry.kind(for: identity(name: "Headset", services: [KnownService.handsFree])), .generic)
        // A Sony vendor ID without the control service or a known model name is not assumed to speak the protocol.
        XCTAssertEqual(AdapterRegistry.kind(for: identity(name: "SRS-XB100", vendor: VendorID.sony)), .generic)
    }

    func testRegistryIgnoresNonAudioDevices() {
        XCTAssertNil(AdapterRegistry.kind(for: identity(name: "Game Controller", services: [], isAudio: false)))
        XCTAssertNil(AdapterRegistry.adapterType(for: identity(name: "Magic Keyboard", services: [], isAudio: false)))
    }

    // MARK: Connect / disconnect

    func testConnectWhenAlreadyConnected() {
        device.isConnectedNow = true
        battery.levels = BatteryLevels(main: 70)
        let a = makeAdapter()
        a.connect()
        XCTAssertEqual(host.states, [.connected])
        XCTAssertEqual(device.opens, 0)
        XCTAssertTrue(a.connected)
        XCTAssertEqual(host.batteries, [BatteryLevels(main: 70)])
    }

    func testConnectPollsUntilMacOSReportsConnection() {
        device.connectsAfterPolls = 3
        let a = makeAdapter()
        a.connect()
        XCTAssertEqual(host.states, [.connecting])
        XCTAssertEqual(device.opens, 1)
        clock.advance(GenericBluetoothAdapter.pollInterval)
        clock.advance(GenericBluetoothAdapter.pollInterval)
        XCTAssertEqual(host.states, [.connecting])
        device.isConnectedNow = true
        clock.advance(GenericBluetoothAdapter.pollInterval)
        XCTAssertEqual(host.states, [.connecting, .connected])
        XCTAssertTrue(a.connected)
        XCTAssertEqual(clock.pendingCount, 0)
    }

    func testConnectTimesOut() {
        device.connectsAfterPolls = nil
        let a = makeAdapter()
        a.connect()
        for _ in 0..<Int(GenericBluetoothAdapter.connectTimeout / GenericBluetoothAdapter.pollInterval) + 2 {
            clock.advance(GenericBluetoothAdapter.pollInterval)
        }
        guard case .disconnected(let reason)? = host.states.last else { return XCTFail("\(host.states)") }
        XCTAssertNotNil(reason)
        XCTAssertFalse(a.connected)
        XCTAssertEqual(clock.pendingCount, 0)
    }

    func testConnectFailsImmediatelyWhenOpenFails() {
        device.openResult = false
        let a = makeAdapter()
        a.connect()
        XCTAssertEqual(host.states.count, 2)
        guard case .disconnected? = host.states.last else { return XCTFail("\(host.states)") }
        XCTAssertFalse(a.connected)
        XCTAssertEqual(clock.pendingCount, 0)
    }

    func testDisconnectClosesAndCancelsPolling() {
        device.connectsAfterPolls = 5
        let a = makeAdapter()
        a.connect()
        a.disconnect()
        XCTAssertEqual(device.closes, 1)
        device.isConnectedNow = true
        clock.advance(GenericBluetoothAdapter.pollInterval)
        // The stale poll must not report "connected" after the user disconnected.
        XCTAssertEqual(host.states.count, 2)
        guard case .disconnected? = host.states.last else { return XCTFail("\(host.states)") }
        XCTAssertFalse(a.connected)
    }

    func testConnectionLostReportsOnlyOnce() {
        device.isConnectedNow = true
        let a = makeAdapter()
        a.connect()
        a.connectionLost()
        a.connectionLost()
        XCTAssertEqual(host.states.count, 2)
        guard case .disconnected? = host.states.last else { return XCTFail("\(host.states)") }
    }

    func testDeactivateStopsPollsSilently() {
        device.connectsAfterPolls = 2
        let a = makeAdapter()
        a.connect()
        a.deactivate()
        device.isConnectedNow = true
        clock.advance(GenericBluetoothAdapter.pollInterval)
        XCTAssertEqual(host.states, [.connecting])
        XCTAssertEqual(device.closes, 0)
    }

    // MARK: Playback to Mac

    func testPullToMacRoutesOutputOnceCoreAudioPublishesDevice() {
        device.isConnectedNow = true
        let a = makeAdapter()
        a.connect()
        a.pullToMac()
        XCTAssertTrue(routing.setCalls.isEmpty)
        clock.advance(GenericBluetoothAdapter.pollInterval)
        routing.headphoneOutput = 42
        clock.advance(GenericBluetoothAdapter.pollInterval)
        XCTAssertEqual(routing.setCalls, [42])
        XCTAssertTrue(a.isMacOutput)
        XCTAssertEqual(clock.pendingCount, 0)
    }

    /// macOS reports the connection "Play on Mac" opened; the app answers with `connect()`.
    func testTheConnectionNoticeDoesNotEndTheWaitForTheOutput() {
        let a = makeAdapter()
        a.pullToMac()
        device.isConnectedNow = true
        clock.advance(GenericBluetoothAdapter.pollInterval)
        a.connect()                                                     // the notice, 1.5 s later
        clock.advance(GenericBluetoothAdapter.pollInterval)
        XCTAssertTrue(routing.setCalls.isEmpty)
        routing.headphoneOutput = 42
        clock.advance(GenericBluetoothAdapter.pollInterval)
        XCTAssertEqual(routing.setCalls, [42])
        XCTAssertEqual(clock.pendingCount, 0)
    }

    func testPullToMacConnectsFirst() {
        device.connectsAfterPolls = 1
        routing.headphoneOutput = 7
        let a = makeAdapter()
        a.pullToMac()
        XCTAssertEqual(device.opens, 1)
        XCTAssertEqual(host.states, [.connecting])
        device.isConnectedNow = true
        clock.advance(GenericBluetoothAdapter.pollInterval)
        XCTAssertEqual(host.states, [.connecting, .connected])
        XCTAssertEqual(routing.setCalls, [7])
    }

    func testPullToMacDoesNothingWhenAlreadyMacOutput() {
        device.isConnectedNow = true
        routing.headphoneOutput = 9
        routing.current = 9
        let a = makeAdapter()
        a.pullToMac()
        XCTAssertTrue(routing.setCalls.isEmpty)
        XCTAssertEqual(host.states, [.connected])
    }

    func testPullToMacGivesUpWhenNoAudioDeviceAppears() {
        device.isConnectedNow = true
        let a = makeAdapter()
        a.pullToMac()
        for _ in 0..<Int(GenericBluetoothAdapter.routeTimeout / GenericBluetoothAdapter.pollInterval) + 2 {
            clock.advance(GenericBluetoothAdapter.pollInterval)
        }
        XCTAssertTrue(routing.setCalls.isEmpty)
        XCTAssertEqual(clock.pendingCount, 0)
        XCTAssertTrue(host.logs.contains { $0.contains("⚠︎") })
    }

    // MARK: Automatic switch

    func testAutoSwitchPullsHeadphonesWhenMacStartsPlaying() {
        device.connectsAfterPolls = 1
        routing.headphoneOutput = 5
        let a = makeAdapter()
        a.playbackStartedOnMac()
        XCTAssertEqual(device.opens, 1)
        device.isConnectedNow = true
        clock.advance(GenericBluetoothAdapter.pollInterval)
        XCTAssertEqual(routing.setCalls, [5])
    }

    func testAutoSwitchSkipsWhenAlreadyConnected() {
        device.isConnectedNow = true
        let a = makeAdapter()
        a.playbackStartedOnMac()
        XCTAssertEqual(device.opens, 0)
        XCTAssertTrue(host.states.isEmpty)
    }

    func testAutoSwitchCooldown() {
        device.connectsAfterPolls = nil
        let a = makeAdapter()
        a.playbackStartedOnMac()
        a.playbackStartedOnMac()
        XCTAssertEqual(device.opens, 1)
        clock.advance(GenericBluetoothAdapter.autoSwitchCooldown + 1)
        a.playbackStartedOnMac()
        XCTAssertEqual(device.opens, 2)
    }

    // MARK: Battery

    func testBatteryRefreshIsThrottled() {
        device.isConnectedNow = true
        battery.levels = BatteryLevels(left: 80, right: 60, caseLevel: 40)
        let a = makeAdapter()
        a.connect()
        XCTAssertEqual(battery.reads, 1)
        a.refreshStatus()
        XCTAssertEqual(battery.reads, 1)
        clock.advance(GenericBluetoothAdapter.batteryInterval)
        a.refreshStatus()
        XCTAssertEqual(battery.reads, 2)
        XCTAssertEqual(host.batteries.last?.overall, 60)
    }

    func testNoBatteryWhenMacOSReportsNone() {
        device.isConnectedNow = true
        battery.levels = nil
        let a = makeAdapter()
        a.connect()
        XCTAssertEqual(host.batteries, [BatteryLevels()])
        XCTAssertNil(host.batteries.last?.overall)
    }

    /// macOS's report failed once and the percentage was gone until the next one, two minutes later.
    func testOneFailedReadKeepsTheLastLevelUntilTheHeadphonesLeave() {
        device.isConnectedNow = true
        battery.levels = BatteryLevels(left: 80, right: 60, caseLevel: 40)
        let a = makeAdapter()
        a.connect()
        battery.levels = nil
        clock.advance(GenericBluetoothAdapter.batteryInterval)
        a.refreshStatus()
        XCTAssertEqual(battery.reads, 2)
        XCTAssertEqual(host.batteries, [BatteryLevels(left: 80, right: 60, caseLevel: 40)], "kept, and not reported as a new level")

        battery.levels = BatteryLevels(left: 70, right: 50, caseLevel: 40)
        clock.advance(GenericBluetoothAdapter.batteryInterval)
        a.refreshStatus()
        XCTAssertEqual(host.batteries.last?.overall, 50)

        // Really gone: the next connection starts without the old level.
        a.connectionLost()
        battery.levels = nil
        a.connect()
        XCTAssertEqual(host.batteries.last, BatteryLevels())
    }

    func testNoBatteryReadWhileDisconnected() {
        let a = makeAdapter()
        a.refreshStatus()
        XCTAssertEqual(battery.reads, 0)
    }

    func testBatteryOverall() {
        XCTAssertEqual(BatteryLevels(main: 55).overall, 55)
        XCTAssertEqual(BatteryLevels(left: 30, right: 90).overall, 30)
        XCTAssertEqual(BatteryLevels(right: 90).overall, 90)
        XCTAssertNil(BatteryLevels(caseLevel: 50).overall)
        XCTAssertTrue(BatteryLevels().isEmpty)
    }

    // MARK: system_profiler parsing (synthetic report, shape of `system_profiler SPBluetoothDataType -json`)

    let report = """
    {"SPBluetoothDataType": [{
      "controller_properties": {"controller_address": "AA:AA:AA:AA:AA:AA"},
      "device_connected": [
        {"Acme Buds": {"device_address": "11:22:33:44:55:66", "device_batteryLevelLeft": "85%",
                       "device_batteryLevelRight": "70%", "device_batteryLevelCase": "100%"}},
        {"Acme Headset": {"device_address": "77:88:99:AA:BB:CC", "device_batteryLevelMain": "42%"}}
      ],
      "device_not_connected": [
        {"Old Speaker": {"device_address": "DD:EE:FF:00:11:22"}},
        {"Odd Values": {"device_address": "01:02:03:04:05:06", "device_batteryLevelMain": "250%"}}
      ]
    }]}
    """.data(using: .utf8)!

    func testParseEarbuds() {
        let b = SystemProfilerBattery.parse(report, address: "11-22-33-44-55-66")
        XCTAssertEqual(b, BatteryLevels(main: nil, left: 85, right: 70, caseLevel: 100))
    }

    func testParseHeadset() {
        XCTAssertEqual(SystemProfilerBattery.parse(report, address: "77:88:99:aa:bb:cc"), BatteryLevels(main: 42))
    }

    func testParseDeviceWithoutBattery() {
        XCTAssertNil(SystemProfilerBattery.parse(report, address: "DD:EE:FF:00:11:22"))
        XCTAssertNil(SystemProfilerBattery.parse(report, address: "01:02:03:04:05:06"))
        XCTAssertNil(SystemProfilerBattery.parse(report, address: "00:00:00:00:00:00"))
        XCTAssertNil(SystemProfilerBattery.parse(Data("not json".utf8), address: "11:22:33:44:55:66"))
    }

    func testPercentValues() {
        XCTAssertEqual(SystemProfilerBattery.percent("85%"), 85)
        XCTAssertEqual(SystemProfilerBattery.percent(" 7 %"), 7)
        XCTAssertEqual(SystemProfilerBattery.percent(100), 100)
        XCTAssertNil(SystemProfilerBattery.percent("101%"))
        XCTAssertNil(SystemProfilerBattery.percent(-1))
        XCTAssertNil(SystemProfilerBattery.percent(nil))
        XCTAssertNil(SystemProfilerBattery.percent("abc"))
    }

    // MARK: Widget snapshot

    func testSnapshotWithoutCapabilitiesMeansFull() throws {
        var s = WidgetSnapshot()
        s.capabilities = nil
        let old = try JSONDecoder().decode(WidgetSnapshot.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(old.caps, .full)
        s.capabilities = .basic
        let basic = try JSONDecoder().decode(WidgetSnapshot.self, from: JSONEncoder().encode(s))
        XCTAssertEqual(basic.caps, .basic)
        XCTAssertFalse(basic.caps.contains(.noiseControl))
    }
}

/// The controller with a generic adapter: device-specific controls, profiles, rules, widgets and
/// Shortcuts commands stay passive (no frames, no errors); "play on Mac" works.
@MainActor
final class GenericControllerTests: XCTestCase {
    func makeController() -> (SonySession, GenericBluetoothAdapter, FakeDevice, FakeRouting) {
        let f = SonySession()
        let hp = f.controller
        let device = FakeDevice()
        device.isConnectedNow = true
        let routing = FakeRouting()
        routing.headphoneOutput = 3
        let battery = FakeBattery()
        battery.levels = BatteryLevels(left: 50, right: 40)
        let g = GenericBluetoothAdapter(device: device,
                                        identity: DeviceIdentity(name: "Acme Buds", address: device.address, isAudio: true),
                                        host: hp, routing: routing, battery: battery,
                                        schedule: { _, body in body() }, now: Date.init)
        hp.use(g)
        g.connect()
        return (f, g, device, routing)
    }

    func testControllerAdoptsBasicCapabilities() {
        let (f, g, _, _) = makeController()
        let hp = f.controller
        XCTAssertTrue(hp.activeAdapter === g)
        XCTAssertEqual(hp.adapterKind, .generic)
        XCTAssertEqual(hp.controlLevel, .basic)
        XCTAssertFalse(hp.has(.noiseControl))
        XCTAssertTrue(hp.has(.playOnMac))
        XCTAssertEqual(hp.state, .connected)
        XCTAssertEqual(hp.deviceName, "Acme Buds")
        XCTAssertEqual(hp.battery, 40)
        XCTAssertEqual(hp.batteryLeft, 50)
        XCTAssertTrue(hp.isEarbuds)
        XCTAssertNil(hp.noiseMode)
        XCTAssertNil(hp.eqPreset)
    }

    func testDeviceControlsSendNothing() {
        let (f, _, _, _) = makeController()
        let hp = f.controller
        f.clear()
        hp.setNoiseMode(.ambient)
        hp.setSpeakToChat(true)
        hp.sendAmbient()
        hp.requestAll()
        hp.refreshSonyBattery()
        XCTAssertTrue(f.written.isEmpty)
    }

    func testProfilesArePassive() {
        let (f, _, _, _) = makeController()
        let hp = f.controller
        f.clear()
        var p = hp.captureProfile()
        p.noiseMode = .noiseCancelling
        hp.apply(p)
        XCTAssertTrue(f.written.isEmpty)
        XCTAssertNil(hp.noiseMode)
    }

    func testShortcutCommandsDoNotThrow() async throws {
        let (f, _, _, routing) = makeController()
        let hp = f.controller
        f.clear()
        let commands: [RemoteCommand] = [.setMode("ambient"), .cycleMode, .setNoiseCancelling(true), .setAmbientLevel(5),
                                         .applyProfile(UUID()), .setEqPreset(1), .setSpeakToChat(false)]
        for c in commands { try await hp.perform(c) }
        XCTAssertTrue(f.written.isEmpty)
        XCTAssertTrue(routing.setCalls.isEmpty)
        try await hp.perform(.playOnMac)
        XCTAssertEqual(routing.setCalls, [3])
    }

    func testPlayOnMacUsesGenericAdapter() {
        let (f, _, _, routing) = makeController()
        f.clear()
        f.controller.playOnMac()
        XCTAssertEqual(routing.setCalls, [3])
        XCTAssertTrue(f.written.isEmpty)
    }

    func testTheShownBatterySurvivesAFailedReadAndGoesWithTheHeadphones() {
        let f = SonySession(), hp = f.controller
        let device = FakeDevice(), battery = FakeBattery(), clock = ManualScheduler()
        device.isConnectedNow = true
        battery.levels = BatteryLevels(main: 64)
        let g = GenericBluetoothAdapter(device: device, identity: DeviceIdentity(name: "Acme Buds", address: device.address, isAudio: true),
                                        host: hp, routing: FakeRouting(), battery: battery,
                                        schedule: { clock.schedule($0, $1) }, now: { clock.now })
        hp.use(g)
        g.connect()
        battery.levels = nil
        clock.advance(GenericBluetoothAdapter.batteryInterval)
        g.refreshStatus()
        XCTAssertEqual(battery.reads, 2)
        XCTAssertEqual(hp.battery, 64)
        g.connectionLost()
        XCTAssertNil(hp.battery)
    }

    func testDisconnectGoesThroughAdapter() {
        let (f, _, device, _) = makeController()
        f.controller.disconnect()
        XCTAssertEqual(device.closes, 1)
        guard case .disconnected = f.controller.state else { return XCTFail("\(f.controller.state)") }
        XCTAssertNil(f.controller.battery)
    }

    func testSonyAdapterRestoresFullControl() {
        let (f, _, _, _) = makeController()
        let hp = f.controller
        hp.use(SonyHeadsetAdapter(device: nil, identity: DeviceIdentity(name: "WH-1000XM5", address: "", isAudio: true), controller: hp))
        XCTAssertEqual(hp.adapterKind, .sony)
        XCTAssertEqual(hp.controlLevel, .full)
        f.controller.model = .wh1000xm5
        f.connect()
        f.clear()
        hp.setNoiseMode(.ambient)
        XCTAssertFalse(f.written.isEmpty, "Sony commands flow again after leaving the generic adapter")
    }
}
