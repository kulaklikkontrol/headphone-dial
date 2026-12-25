import XCTest

/// "Play on Mac / leave to iPhone" and automatic switching for headphones without a brand adapter.
@MainActor
final class UniversalHandoffTests: XCTestCase {
    private var device: FakeDevice!
    private var clock: ManualScheduler!
    private var hp: HeadphoneController!

    override func setUp() async throws {
        device = FakeDevice()
        clock = ManualScheduler()
        HeadphoneController.previewMode = true   // no real Bluetooth, also when this class runs on its own
        hp = HeadphoneController()
        UniversalHandoffClock.shared.releasedAt = .distantPast
        UniversalHandoffClock.shared.releasedToPhone = false
        let clock = clock!
        let identity = DeviceIdentity(name: "Acme Buds", address: device.address, vendorID: nil, productID: nil,
                                      serviceUUIDs: [KnownService.audioSink], isAudio: true)
        hp.use(GenericBluetoothAdapter(device: device, identity: identity, host: hp, routing: FakeRouting(),
                                       battery: FakeBattery(), schedule: { d, b in clock.schedule(d, b) },
                                       now: { clock.now }))
        hp.state = .disconnected(nil)
    }

    override func tearDown() async throws {
        hp.genericAdapter?.deactivate()
        UniversalHandoffClock.shared.releasedAt = .distantPast
        UniversalHandoffClock.shared.releasedToPhone = false
    }

    func testHeadphoneWithoutBrandAdapterOffersHandoffAndAutoSwitch() {
        XCTAssertEqual(hp.adapterKind, .generic)
        XCTAssertTrue(hp.canHandOffAudio)
        XCTAssertTrue(hp.canAutoSwitchToMac)
        hp.state = .connected
        XCTAssertFalse(hp.canAutoSwitchToMac, "already on the Mac: nothing to switch")
    }

    func testMacPlaybackOpensTheConnection() {
        hp.macPlaybackStarted()
        XCTAssertEqual(device.opens, 1)
    }

    func testLeaveToPhoneClosesTheConnectionAndIsNotUndoneRightAway() {
        device.isConnectedNow = true
        hp.state = .connected
        hp.releaseToPhone()
        XCTAssertEqual(device.closes, 1)
        XCTAssertFalse(device.isConnectedNow)
        guard case .disconnected = hp.state else { return XCTFail("state \(hp.state)") }
        hp.macPlaybackStarted()
        XCTAssertEqual(device.opens, 0, "audio still playing on the Mac must not pull the headphones straight back")
        UniversalHandoffClock.shared.releasedAt = Date().addingTimeInterval(-UniversalHandoffClock.releaseGrace - 1)
        hp.macPlaybackStarted()
        XCTAssertEqual(device.opens, 1)
    }

    func testPlayOnMacClearsTheUserDisconnect() {
        hp.userDisconnected = true
        hp.playOnMac()
        XCTAssertFalse(hp.userDisconnected)
        XCTAssertEqual(device.opens, 1)
    }

    func testDisconnectByHandIsNotUndoneByMacPlayback() {
        device.isConnectedNow = true
        hp.state = .connected
        hp.disconnect()
        XCTAssertTrue(hp.userDisconnected)
        hp.macPlaybackStarted()
        XCTAssertEqual(device.opens, 0, "\"Disconnect\" means stay away, as with Sony headphones")
        hp.playOnMac()
        XCTAssertEqual(device.opens, 1, "the button still brings them back")
    }

    /// The rating request and the self-test report count automatic switches, not attempts that never began.
    func testOnlyARealSwitchIsReported() {
        var started = 0
        hp.userDisconnected = true
        hp.macPlaybackStarted { started += 1 }
        XCTAssertEqual(started, 0, "\"Disconnect\": nothing begins")
        hp.userDisconnected = false
        hp.macPlaybackStarted { started += 1 }
        XCTAssertEqual(started, 1)
        hp.macPlaybackStarted { started += 1 }
        XCTAssertEqual(started, 1, "the pause between two switches")
    }

    /// The menu's "Connect" only looked for headphones macOS had already connected.
    func testConnectInTheMenuOpensTheConnection() {
        device.isConnectedNow = true
        hp.state = .connected
        hp.disconnect()
        XCTAssertFalse(device.isConnectedNow)
        XCTAssertTrue(hp.connectLastUsed())
        XCTAssertEqual(device.opens, 1)
        XCTAssertFalse(hp.userDisconnected)
        XCTAssertFalse(HeadphoneController().connectLastUsed(), "no pair at all")
    }

    func testScanningDuringAConnectionAttemptKeepsIt() {
        hp.state = .connecting
        hp.showNothingConnected()
        XCTAssertEqual(hp.state, .connecting)
        hp.state = .disconnected(nil)
        hp.showNothingConnected()
        guard case .disconnected(let reason) = hp.state else { return XCTFail("state \(hp.state)") }
        XCTAssertNotNil(reason)
    }

    func testAutomaticSwitchBackFromThePhoneEndsTheUserDisconnect() {
        device.isConnectedNow = true
        hp.state = .connected
        hp.releaseToPhone()
        XCTAssertTrue(hp.userDisconnected)
        UniversalHandoffClock.shared.releasedAt = .distantPast
        hp.macPlaybackStarted()
        for _ in 0..<5 where hp.state != .connected { clock.advance(1) }
        XCTAssertEqual(hp.state, .connected)
        XCTAssertFalse(hp.userDisconnected, "the headphones are in use on this Mac again")
    }

    func testBatteryOfHeadphonesThatLeftIsNotShown() {
        let g = hp.genericAdapter!
        hp.state = .connected
        hp.adapter(g, didUpdateBattery: BatteryLevels(main: 40))
        XCTAssertEqual(hp.battery, 40)
        hp.adapter(g, didChange: .disconnected(nil))
        XCTAssertNil(hp.battery)
        // A brand channel that ends after the connection reports macOS's last number once more.
        hp.adapter(g, didUpdateBattery: BatteryLevels(main: 40))
        XCTAssertNil(hp.battery)
    }

    func testDisconnectEndsTheLeaveToPhoneState() {
        hp.releaseToPhone()
        XCTAssertTrue(UniversalHandoffClock.shared.releasedToPhone)
        hp.disconnect()
        XCTAssertFalse(UniversalHandoffClock.shared.releasedToPhone)
    }
}
