import XCTest

/// 1.2 to 1.7 never recorded a battery level: the calls were lost when the Sony layer was rewritten and
/// the chart on Stats stayed empty. Each way a level reaches the controller is checked here.
@MainActor
final class BatteryHistoryTests: XCTestCase {
    private let suite = "battery-history-tests"
    private var defaults: UserDefaults!
    private var session: SonySession!
    private var history: BatteryHistory!
    private var hp: HeadphoneController { session.controller }

    override func setUp() async throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
        history = BatteryHistory(defaults: defaults)
        session = SonySession()
        hp.batteryHistory = history
    }

    override func tearDown() async throws {
        hp.disconnectSony()
        defaults.removePersistentDomain(forName: suite)
    }

    private var levels: [Int] { history.samples.map(\.level) }

    private func connect(name: String) {
        session.begin(name: name)
        session.acknowledge()
        session.device([0x01, 0x00, 0x03, 0x00, 0x20, 0x16, 0x00, 0x00])
        session.drain()
    }

    private func useGenericAdapter() -> GenericBluetoothAdapter {
        let device = FakeDevice()
        let adapter = GenericBluetoothAdapter(device: device,
                                              identity: DeviceIdentity(name: device.displayName, address: device.address, isAudio: true),
                                              host: hp, routing: FakeRouting(), battery: FakeBattery())
        hp.use(adapter)
        return adapter
    }

    func testHeadsetLevelsAreRecordedAndSaved() {
        connect(name: "WH-1000XM5")
        session.device([0x23, 0x00, 0x27, 0x00], sequence: 1)      // answer to the read: 39%
        session.device([0x25, 0x00, 0x26, 0x01], sequence: 0)      // the headphones' own report: 38%, charging
        XCTAssertEqual(levels, [39, 38])
        XCTAssertEqual(history.samples.map(\.charging), [false, true])
        XCTAssertEqual(BatteryHistory(defaults: defaults).samples, history.samples, "Read back after a relaunch")
    }

    func testEarbudsRecordTheLowerOfTheTwo() {
        connect(name: "WF-C700N")
        session.device([0x23, 0x09, 0x20, 0x00, 0x30, 0x00], sequence: 1)
        XCTAssertEqual(levels, [32])
        session.device([0x25, 0x09, 0x00, 0x00, 0x30, 0x00], sequence: 0)   // left one in the case
        XCTAssertEqual(levels, [32, 48])
        session.device([0x25, 0x09, 0x00, 0x00, 0x00, 0x00], sequence: 1)   // both in the case
        session.device([0x25, 0x0a, 0x13, 0x00], sequence: 0)               // the case's own level
        XCTAssertEqual(levels, [32, 48], "No level, nothing to record")
    }

    func testLevelsFromMacOSAndBrandAdaptersAreRecorded() {
        let adapter = useGenericAdapter()
        hp.adapter(adapter, didUpdateBattery: BatteryLevels(main: 70))
        XCTAssertEqual(levels, [], "not connected: an old level")
        hp.adapter(adapter, didChange: .connected)
        hp.adapter(adapter, didUpdateBattery: BatteryLevels(main: 64))
        hp.adapter(adapter, didUpdateBattery: BatteryLevels(left: 60, right: 55, caseLevel: 20))
        hp.adapter(adapter, didUpdateBattery: BatteryLevels())
        XCTAssertEqual(levels, [64, 55])
    }

    func testDemoIsNotRecorded() {
        hp.startDemo()
        XCTAssertEqual(hp.battery, 72)
        hp.startDemo(brandID: "jbl")
        if let adapter = hp.activeAdapter { hp.adapter(adapter, didUpdateBattery: BatteryLevels(main: 50)) }
        XCTAssertEqual(hp.battery, 50)
        XCTAssertEqual(levels, [])
    }

    func testSameLevelIsNotRecordedAgainRightAway() {
        connect(name: "WH-1000XM5")
        session.device([0x23, 0x00, 0x27, 0x00], sequence: 1)
        session.device([0x25, 0x00, 0x27, 0x00], sequence: 0)
        XCTAssertEqual(levels, [39])
    }

    /// The app itself must keep the levels; only tests and previews start without a history.
    func testTheAppRecordsIntoTheSharedHistory() {
        XCTAssertNil(HeadphoneController.defaultBatteryHistory(preview: true))
        XCTAssertTrue(HeadphoneController.defaultBatteryHistory(preview: false) === BatteryHistory.shared)
        XCTAssertNil(SonySession().controller.batteryHistory)
    }
}
