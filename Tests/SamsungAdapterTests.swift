// Test vectors: written by hand on 25.11.2026 from docs/protocols/samsung.md ([GBB]
// GalaxyBuds-BatteryLevel, rev e01596e, buds_battery.py, MIT). OLD generation only (Galaxy Buds 2019,
// Buds+, Buds Live, Buds Pro): start byte, message code data[3] = 96/97 and the battery byte positions.
// Buds2 and newer are out of scope. No capture from real earbuds. The adapter is EXPERIMENTAL,
// untested on hardware, and passive (never writes).
import XCTest

enum GalaxyBudsVector {
    //                       0  1  2  3  4  5  6  7  8  9  10 11
    static let plus97 = "FD 00 00 61 00 00 50 4B 00 00 3C 00"   // msg 97: L 80, R 75, case [10] 60
    static let plus96 = "FD 00 00 60 00 00 50 4B 00 00 00 3C"   // msg 96: case [11] 60
    static let plusNoCase = "FD 00 00 61 00 00 50 4B"           // no case byte
    static let buds2019 = "FE 00 00 61 00 50 4B"                // L [5] 80, R [6] 75
}

@MainActor
final class SamsungAdapterTests: XCTestCase {

    // MARK: Parsing ([GBB] Çerçeve, Pil)

    func testBudsPlusLayout() {
        XCTAssertEqual(SamsungBudsLayout.budsPlus.parse(hexBytes(GalaxyBudsVector.plus97)), SamsungBudsStatus(left: 80, right: 75, caseLevel: 60))
        XCTAssertEqual(SamsungBudsLayout.budsPlus.parse(hexBytes(GalaxyBudsVector.plus96)), SamsungBudsStatus(left: 80, right: 75, caseLevel: 60))
        XCTAssertEqual(SamsungBudsLayout.budsPlus.parse(hexBytes(GalaxyBudsVector.plusNoCase)), SamsungBudsStatus(left: 80, right: 75, caseLevel: nil))
    }

    func testBuds2019Layout() {
        XCTAssertEqual(SamsungBudsLayout.buds2019.parse(hexBytes(GalaxyBudsVector.buds2019)), SamsungBudsStatus(left: 80, right: 75, caseLevel: nil))
    }

    func testMalformedMessagesAreRejected() {
        var caseTooHigh = hexBytes(GalaxyBudsVector.plus97); caseTooHigh[10] = 0xC8
        XCTAssertEqual(SamsungBudsLayout.budsPlus.parse(caseTooHigh), SamsungBudsStatus(left: 80, right: 75, caseLevel: nil),
                       "an impossible case level is dropped, the earbuds stay")
        var leftTooHigh = hexBytes(GalaxyBudsVector.plus97); leftTooHigh[6] = 0x65
        XCTAssertNil(SamsungBudsLayout.budsPlus.parse(leftTooHigh))
        var rightTooHigh = hexBytes(GalaxyBudsVector.buds2019); rightTooHigh[6] = 0xFF
        XCTAssertNil(SamsungBudsLayout.buds2019.parse(rightTooHigh))
        XCTAssertNil(SamsungBudsLayout.buds2019.parse(hexBytes(GalaxyBudsVector.plus97)), "wrong start byte")
        XCTAssertNil(SamsungBudsLayout.budsPlus.parse(hexBytes(GalaxyBudsVector.buds2019)), "wrong start byte")
        XCTAssertNil(SamsungBudsLayout.budsPlus.parse(hexBytes("FD 00 00 61 00 00 50")), "too short")
        XCTAssertNil(SamsungBudsLayout.buds2019.parse(hexBytes("FE 00 00 61 00 50")), "too short")
        XCTAssertNil(SamsungBudsLayout.budsPlus.parse(hexBytes("FD 00 00 62 00 00 50 4B 00 00 3C 00")), "other message code")
        XCTAssertNil(SamsungBudsLayout.budsPlus.parse([]))
        XCTAssertNil(SamsungBudsLayout.budsPlus.parse(hexBytes("FD 00 00")))
    }

    func testOnlyOldGenerationNamesMatch() {
        XCTAssertEqual(SamsungBudsLayout.layout(forName: "Galaxy Buds"), .buds2019)
        XCTAssertEqual(SamsungBudsLayout.layout(forName: "Galaxy Buds (A1B2)"), .buds2019)
        XCTAssertEqual(SamsungBudsLayout.layout(forName: "Galaxy Buds+"), .budsPlus)
        XCTAssertEqual(SamsungBudsLayout.layout(forName: "Galaxy Buds Live"), .budsPlus)
        XCTAssertEqual(SamsungBudsLayout.layout(forName: "Galaxy Buds Pro"), .budsPlus)
        for newer in ["Galaxy Buds2", "Galaxy Buds2 Pro", "Galaxy Buds FE", "Galaxy Buds3", "Galaxy Buds3 Pro", "Galaxy Buds Pro 2"] {
            XCTAssertNil(SamsungBudsLayout.layout(forName: newer), newer)
        }
    }

    // MARK: Session (fake transport)

    func makeAdapter<A: SamsungBudsBaseAdapter>(_ type: A.Type, host: FakeHost, name: String,
                                                 battery: FakeBattery? = nil) -> A {
        let battery = battery ?? FakeBattery()
        let device = FakeDevice()
        let identity = DeviceIdentity(name: name, address: device.address, vendorID: nil, productID: nil,
                                      serviceUUIDs: [KnownService.audioSink], isAudio: true)
        let makeBasic: (AdapterHost) -> GenericBluetoothAdapter = {
            GenericBluetoothAdapter(device: device, identity: identity, host: $0, routing: FakeRouting(),
                                    battery: battery, schedule: { _, _ in }, now: { Date() })
        }
        let adapter: SamsungBudsBaseAdapter = type == SamsungBuds2019Adapter.self
            ? SamsungBuds2019Adapter(device: device, identity: identity, host: host, makeBasic: makeBasic, openChannel: { _, _ in })
            : SamsungBudsAdapter(device: device, identity: identity, host: host, makeBasic: makeBasic, openChannel: { _, _ in })
        return adapter as! A
    }

    func testPassiveSessionReportsBattery() {
        let host = FakeHost()
        let a = makeAdapter(SamsungBudsAdapter.self, host: host, name: "Galaxy Buds Pro")
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(GalaxyBudsVector.plus97)))
        a.refreshStatus()
        XCTAssertEqual(host.batteries.last, BatteryLevels(main: nil, left: 80, right: 75, caseLevel: 60))
        XCTAssertEqual(a.status, SamsungBudsStatus(left: 80, right: 75, caseLevel: 60))
        XCTAssertTrue(written.isEmpty, "passive: never writes")
    }

    func testAnEarbudThatIsOffIsNotAnEmptyBattery() {
        let host = FakeHost()
        let a = makeAdapter(SamsungBuds2019Adapter.self, host: host, name: "Galaxy Buds")
        a.handleLink(.opened)
        var bytes = hexBytes(GalaxyBudsVector.buds2019)
        bytes[5] = 0
        a.handleLink(.data(bytes))
        XCTAssertEqual(host.batteries.last, BatteryLevels(main: nil, left: nil, right: 75, caseLevel: nil))
        XCTAssertEqual(host.batteries.last?.overall, 75)
    }

    func testBuds2019Session() {
        let host = FakeHost()
        let a = makeAdapter(SamsungBuds2019Adapter.self, host: host, name: "Galaxy Buds")
        a.link.writeOverride = { _ in XCTFail("passive adapter wrote"); return true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(GalaxyBudsVector.plus97)))   // FD layout on a 2019 device: ignored
        XCTAssertEqual(a.ignoredMessages, 1)
        a.handleLink(.data(hexBytes(GalaxyBudsVector.buds2019)))
        XCTAssertEqual(host.batteries.last, BatteryLevels(main: nil, left: 80, right: 75, caseLevel: nil))
    }

    func testCorruptMessagesKeepTheLastGoodValue() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let a = makeAdapter(SamsungBudsAdapter.self, host: host, name: "Galaxy Buds+")
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(GalaxyBudsVector.plus97)))
        let reports = host.batteries.count
        a.handleLink(.data(hexBytes("FD 00 00 61 00 00 FF FF")))
        a.handleLink(.data(hexBytes("12 34")))
        a.handleLink(.data([]))
        XCTAssertEqual(a.ignoredMessages, 3)
        XCTAssertEqual(host.batteries.count, reports)
        XCTAssertEqual(a.status?.left, 80)
        XCTAssertEqual(DiagnosticsLog.shared.snapshot.failures.filter { $0.kind == .samsung }.map(\.code), ["PARSE"],
                       "only the broken battery message is an error; short noise is just ignored")
    }

    func testOtherMessageCodesAreNotErrors() {
        DiagnosticsLog.shared.reset()
        let a = makeAdapter(SamsungBudsAdapter.self, host: FakeHost(), name: "Galaxy Buds+")
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes("FD 00 00 42 01 02 03 04")))   // a message code the adapter does not read
        XCTAssertEqual(a.ignoredMessages, 1)
        XCTAssertTrue(DiagnosticsLog.shared.snapshot.failures.isEmpty)
        XCTAssertEqual(DiagnosticsLog.shared.snapshot.events.count, 1, "still recorded as a received frame")
    }

    func testLinkLossLeavesGenericLayer() {
        let host = FakeHost()
        let a = makeAdapter(SamsungBudsAdapter.self, host: host, name: "Galaxy Buds Live")
        a.handleLink(.opened)
        a.handleLink(.closed("bağlantı koptu"))
        XCTAssertFalse(a.channelOpen)
        XCTAssertTrue(host.logs.contains { $0.contains("temel kontroller sürüyor") })
        a.refreshStatus()
    }

    func testBatteryFallsBackToMacOSWhenTheChannelEnds() {
        let ends: [(String, @MainActor (SamsungBudsAdapter) -> Void)] = [
            ("closed", { $0.handleLink(.closed("bağlantı koptu")) }),
            ("lost", { $0.connectionLost() }),
            ("deactivate", { $0.deactivate() }),
        ]
        for (name, end) in ends {
            let host = FakeHost()
            let mac = FakeBattery()
            mac.levels = BatteryLevels(main: nil, left: 40, right: 45, caseLevel: nil)
            let a = makeAdapter(SamsungBudsAdapter.self, host: host, name: "Galaxy Buds Pro", battery: mac)
            a.connect()   // generic layer connects and reads macOS's battery
            XCTAssertEqual(host.batteries.last, mac.levels, name)
            a.handleLink(.opened)
            a.handleLink(.data(hexBytes(GalaxyBudsVector.plus97)))
            XCTAssertEqual(host.batteries.last, BatteryLevels(main: nil, left: 80, right: 75, caseLevel: 60), name)
            end(a)
            XCTAssertEqual(host.batteries.last, mac.levels, "\(name): back to macOS's battery")
            XCTAssertNil(a.status, name)
        }
    }

    // MARK: Routing

    func identity(_ name: String, services: Set<String> = [KnownService.audioSink]) -> DeviceIdentity {
        DeviceIdentity(name: name, address: "11:22:33:44:55:66", vendorID: nil, productID: nil, serviceUUIDs: services, isAudio: true)
    }

    func testRouting() {
        BrandSwitchFixture.withUnsetSwitches { routing() }
    }

    private func routing() {
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("Galaxy Buds Pro"), experimental: true), .samsung)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("Galaxy Buds"), experimental: true), .samsung)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("Galaxy Buds Pro"), experimental: false), .generic)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("Galaxy Buds2 Pro"), experimental: true), .generic,
                       "new generation is not handled")
        XCTAssertEqual(SamsungBudsAdapter.matchScore(identity("Galaxy Buds")), 0, "2019 goes to its own adapter")
        XCTAssertEqual(SamsungBuds2019Adapter.matchScore(identity("Galaxy Buds", services: [SamsungBuds2019Adapter.serviceUUID])), 60)
        XCTAssertEqual(SamsungBuds2019Adapter.matchScore(identity("Galaxy Buds Pro")), 0)
        XCTAssertEqual(SupportBadge.current(adapterKind: .samsung, isHardwareTested: false), .experimental)
    }

    func testOwnSwitchIsOffByDefaultAndNotInherited() {
        BrandSwitchFixture.assertOwnSwitch(.samsung, device: identity("Galaxy Buds Pro"), other: identity("HUAWEI FreeBuds Pro 5"))
    }
}
