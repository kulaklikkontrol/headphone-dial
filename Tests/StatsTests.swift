import XCTest

/// Time left, the battery chart and the listening days.
@MainActor
final class StatsTests: XCTestCase {
    private let suite = "stats-tests"
    private var defaults: UserDefaults!

    override func setUp() async throws {
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
        defaults.removePersistentDomain(forName: suite)
    }
    override func tearDown() async throws { defaults.removePersistentDomain(forName: suite) }

    // MARK: Time left

    private func history(_ samples: [(hoursAgo: Double, level: Int, device: String?)]) throws -> BatteryHistory {
        let now = Date()
        let list = samples.map { BatteryHistory.Sample(t: now.addingTimeInterval(-$0.hoursAgo * 3600), level: $0.level, charging: false, device: $0.device) }
        defaults.set(try JSONEncoder().encode(list), forKey: "batteryHistory")
        return BatteryHistory(defaults: defaults)
    }

    func testSteadyUseIsMeasured() throws {
        let h = try history([(2, 90, "A"), (1, 85, "A"), (0, 80, "A")])
        let e = try XCTUnwrap(h.estimate(level: 80, charging: false, ratedHours: 30, device: "A"))
        XCTAssertTrue(e.measured)
        XCTAssertEqual(e.hours, 16, accuracy: 0.1)
    }

    /// Earbuds in their case are not connected: no sample says "charging", the level is simply higher.
    func testAnUnseenRechargeStartsANewMeasurement() throws {
        let h = try history([(5.5, 100, "A"), (2.5, 70, "A"), (2, 98, "A"), (0, 90, "A")])
        let e = try XCTUnwrap(h.estimate(level: 90, charging: false, ratedHours: 8, device: "A"))
        XCTAssertTrue(e.measured)
        XCTAssertEqual(e.hours, 22.5, accuracy: 0.1, "8% in 2 h, not 10% in 5.5 h")
    }

    func testASmallRiseIsNotARecharge() throws {
        let h = try history([(2, 90, "A"), (1, 84, "A"), (0.9, 85, "A"), (0, 80, "A")])
        XCTAssertEqual(try XCTUnwrap(h.estimate(level: 80, charging: false, ratedHours: 30, device: "A")).hours, 16, accuracy: 0.1)
    }

    func testAnotherPairIsNotMeasuredWithTheFirstOnesLevels() throws {
        let h = try history([(1, 90, "A"), (0, 40, "B")])
        let b = try XCTUnwrap(h.estimate(level: 40, charging: false, ratedHours: 30, device: "B"))
        XCTAssertFalse(b.measured)
        XCTAssertEqual(b.hours, 12, accuracy: 0.01)
        let back = try history([(2, 90, "A"), (1, 40, "B"), (0, 80, "A")])
        XCTAssertEqual(try XCTUnwrap(back.estimate(level: 80, charging: false, ratedHours: 30, device: "A")).hours, 16, accuracy: 0.1)
    }

    func testTheChartDoesNotJoinTwoPairs() {
        let now = Date()
        func s(_ minutes: Double, _ level: Int, _ device: String?) -> BatteryHistory.Sample {
            .init(t: now.addingTimeInterval(-minutes * 60), level: level, charging: false, device: device)
        }
        XCTAssertEqual(BatteryChartData(samples: [s(40, 90, "A"), s(20, 88, "A"), s(10, 40, "B"), s(5, 39, "B")], days: 1, now: now).runs.count, 2)
    }

    // MARK: Listening days

    func testADayThatComesBackContinues() throws {
        let stats = ListeningStats(defaults: defaults)
        let day = Date(timeIntervalSince1970: 1_790_000_000)
        stats.tick(seconds: 100, connected: true, playing: true, volume: 50, now: day)
        stats.tick(seconds: 10, connected: true, playing: true, volume: 50, now: day.addingTimeInterval(86400))
        stats.tick(seconds: 5, connected: true, playing: true, volume: 50, now: day)        // flew west over midnight
        XCTAssertEqual(stats.days.map(\.playing), [105, 10])
        XCTAssertEqual(stats.days.map(\.id), stats.days.map(\.id).sorted())
    }

    func testDaysFollowTheTimeZoneOfTheMac() {
        let evening = ISO8601DateFormatter().date(from: "2026-12-24T22:30:00Z")!
        XCTAssertEqual(ListeningStats.dayID(evening, in: TimeZone(identifier: "Europe/Istanbul")!), "2026-12-25")
        XCTAssertEqual(ListeningStats.dayID(evening, in: TimeZone(identifier: "America/New_York")!), "2026-12-24")
    }

    /// Chile's clocks go forward at midnight: 2026-09-06 has no 00:00.
    func testADayWithoutMidnightKeepsItsDate() {
        let zone = TimeZone(identifier: "America/Santiago")!
        XCTAssertEqual(ListeningStats.dayID(ListeningStats.Day(id: "2026-09-06").date(in: zone), in: zone), "2026-09-06")
    }
}

/// The demo leaves nothing behind, and Shortcuts finds its choices while the headphones are away.
@MainActor
final class DemoAndShortcutTests: XCTestCase {
    private var hp: HeadphoneController!
    private var store: ProfileStore { .shared }
    private var globalPull = false
    private var active: UUID?

    override func setUp() async throws {
        HeadphoneController.previewMode = true
        hp = HeadphoneController()
        globalPull = store.autoPullAudio
        active = store.activeProfileID
    }
    override func tearDown() async throws {
        hp.genericAdapter?.deactivate()
        store.autoPullAudio = globalPull
        store.activeProfileID = active
    }

    func testTheDemoSwitchDoesNotChangeTheRealSetting() {
        store.autoPullAudio = false
        for start in [{ $0.startDemo() }, { $0.startDemo(brandID: "beats") }] as [(HeadphoneController) -> Void] {
            start(hp)
            XCTAssertFalse(hp.autoPullBinding.wrappedValue)
            hp.autoPullBinding.wrappedValue = true
            XCTAssertTrue(hp.autoPullBinding.wrappedValue, "the switch moves, also for brands that start with off")
            XCTAssertFalse(store.autoPullAudio)
            hp.leaveDemo()
            XCTAssertFalse(hp.autoPullBinding.wrappedValue)
        }
    }

    func testLeavingTheSonyDemoForgetsItsHeadphonesAndProfile() {
        let mine = UUID()
        store.activeProfileID = mine
        hp.startDemo()
        XCTAssertNil(store.activeProfileID)
        store.activeProfileID = store.profiles.first?.id
        hp.startDemo(brandID: "jbl")
        hp.startDemo()
        hp.leaveDemo()
        XCTAssertNil(hp.activeAdapter, "\"WH-1000XM5\" of the demo was shown as the headphones that are not connected")
        XCTAssertEqual(hp.adapterKind, .sony)
        XCTAssertNil(hp.brandMatch)
        XCTAssertFalse(hp.isDemo)
        XCTAssertEqual(store.activeProfileID, mine)
    }

    func testAnotherPairStartsWithoutTheFirstOnesValues() {
        func pair(_ address: String) -> GenericBluetoothAdapter {
            GenericBluetoothAdapter(device: FakeDevice(), identity: DeviceIdentity(name: "Acme \(address.suffix(2))", address: address, isAudio: true),
                                    host: hp, routing: FakeRouting(), battery: FakeBattery())
        }
        hp.use(pair("AA:BB:CC:DD:EE:31"))
        hp.firmware = "1.2.3"
        hp.use(pair("AA:BB:CC:DD:EE:32"))
        XCTAssertNil(hp.firmware)
    }

    func testShortcutChoicesStayWhileTheHeadphonesAreAway() {
        hp.state = .connected
        hp.eqPresets = EqualizerPreset.xm5Defaults
        let near = WidgetBridge.snapshot(hp, store, last: WidgetSnapshot())
        XCTAssertEqual(near.eqPresets.count, EqualizerPreset.xm5Defaults.count)
        hp.state = .disconnected(nil)
        hp.eqPresets = []
        let away = WidgetBridge.snapshot(hp, store, last: near)
        XCTAssertEqual(away.eqPresets, near.eqPresets)
        XCTAssertEqual(away.selectableProfiles, store.profiles.map(\.summary))
        XCTAssertFalse(away.selectableProfiles.isEmpty)

        hp.use(GenericBluetoothAdapter(device: FakeDevice(), identity: DeviceIdentity(name: "Acme", address: "AA:BB:CC:DD:EE:33", isAudio: true),
                                       host: hp, routing: FakeRouting(), battery: FakeBattery()))
        let basic = WidgetBridge.snapshot(hp, store, last: away)
        XCTAssertEqual(basic.profiles, [], "the widget offers no profile buttons for headphones without settings")
        XCTAssertFalse(basic.selectableProfiles.isEmpty)
    }

    /// A WH-1000XM6 has other presets than the demo's XM5: the saved ones must stay selectable.
    func testTheDemosEqualizerListDoesNotReplaceTheRealOne() {
        hp.state = .connected
        hp.eqPresets = EqualizerPreset.xm6Defaults
        let mine = WidgetBridge.snapshot(hp, store, last: WidgetSnapshot())
        hp.state = .disconnected(nil)
        hp.startDemo()
        XCTAssertEqual(WidgetBridge.snapshot(hp, store, last: mine).eqPresets, mine.eqPresets)
        hp.leaveDemo()
        hp.state = .connecting
        hp.eqPresets = EqualizerPreset.xm5Defaults
        XCTAssertEqual(WidgetBridge.snapshot(hp, store, last: mine).eqPresets, mine.eqPresets, "assumed by name, not read")
    }

    func testTheDemoKeepsAnEarlierDisconnect() {
        hp.userDisconnected = true
        hp.startDemo(brandID: "jbl")
        XCTAssertFalse(hp.leaveDemo(), "no search: Sony headphones are still connected to macOS and would be taken back")
        XCTAssertTrue(hp.userDisconnected)
        hp.userDisconnected = false
        hp.startDemo()
        XCTAssertTrue(hp.leaveDemo())
    }

    func testBatteryAnswerTellsMissingHeadphonesFromAMissingLevel() throws {
        var s = WidgetSnapshot()
        XCTAssertThrowsError(try s.batteryLevel()) { XCTAssertEqual($0 as? CommandError, .notConnected) }
        s.connected = true
        XCTAssertThrowsError(try s.batteryLevel()) { XCTAssertEqual($0 as? CommandError, .noBattery) }
        s.battery = 40
        XCTAssertEqual(try s.batteryLevel(), 40)
    }

    func testSnapshotsFromBeforeKeepTheirProfiles() throws {
        let old = try JSONDecoder().decode(WidgetSnapshot.self, from: Data(#"""
        {"connected":true,"appRunning":true,"deviceName":"x","charging":false,"earbuds":false,"eqPresets":[],
         "profiles":[{"id":"6F9619FF-8B86-D011-B42D-00C04FC964FF","name":"Ofis","symbol":"star"}],"updated":0}
        """#.utf8))
        XCTAssertEqual(old.selectableProfiles.map(\.name), ["Ofis"])
    }
}
