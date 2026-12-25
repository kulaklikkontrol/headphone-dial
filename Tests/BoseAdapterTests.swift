// Test vectors: built by hand on 25.11.2026 from the packet layout and the examples in
// docs/protocols/bose.md (source: bosectl rev d712d95, MIT, NOTES.md / README.md). Payload values
// are examples chosen inside the documented ranges. None of these bytes were captured from real
// headphones; the adapter is EXPERIMENTAL and untested on hardware.
import XCTest

enum BoseVector {
    static let getBattery = "02 02 01 00"
    static let getMode = "1F 03 01 00"
    static let getCNC = "01 05 01 00"
    static let getEQ = "01 07 01 00"
    static let getSource = "05 01 01 00"

    static let batteryHeadphones = "02 02 03 04 50 FF FF 00"                         // 80 %
    static let batteryEarbuds = "02 02 03 0C 50 FF FF 01 4B FF FF 02 28 FF FF 03"     // R 80, L 75, case 40
    static let modeQuiet = "1F 03 03 01 00"
    static let modeAware = "1F 03 03 01 01"
    static let cnc = "01 05 03 03 0A 07 01"                                         // 10 steps, at 7, on
    static let eq = "01 07 03 0C F6 0A 05 00 F6 0A 00 01 F6 0A F7 02"                 // bass 5, mid 0, treble -9
    static let source = "05 01 03 09 00 06 01 AA BB CC DD EE FF"                      // Bluetooth, AA:BB:..

    static let startQuiet = "1F 03 05 02 00 00"
    static let startAware = "1F 03 05 02 01 00"
    static let modeResultEmpty = "1F 03 06 00"
    static let setBass5 = "01 07 02 02 05 00"
    static let setTrebleMinus10 = "01 07 02 02 F6 02"
    static let routeToMac = "04 0C 05 07 82 11 22 33 44 55 66"
    static let routeResult = "04 0C 06 07 82 11 22 33 44 55 66"
    static let routeAuthError = "04 0C 04 01 05"
}

@MainActor
final class BoseAdapterTests: XCTestCase {

    // MARK: Packets

    func testRequestBytes() {
        XCTAssertEqual(BoseAdapter.startRequests.map(\.bytes),
                       [BoseVector.getBattery, BoseVector.getMode, BoseVector.getCNC, BoseVector.getEQ, BoseVector.getSource].map(hexBytes))
        XCTAssertEqual(BoseAdapter.startMode(1).bytes, hexBytes(BoseVector.startAware))
        XCTAssertEqual(BoseAdapter.setEQ(band: 0, value: 5).bytes, hexBytes(BoseVector.setBass5))
        XCTAssertEqual(BoseAdapter.setEQ(band: 2, value: -30).bytes, hexBytes(BoseVector.setTrebleMinus10), "clamped to -10")
        XCTAssertEqual(BoseAdapter.startRouting([0x11, 0x22, 0x33, 0x44, 0x55, 0x66]).bytes, hexBytes(BoseVector.routeToMac))
        XCTAssertEqual(BMAPFrame(block: 2, function: 2, op: .get, deviceID: 1, port: 2).bytes[2], 0x61)
    }

    func testParseManyKeepsPartialPacket() throws {
        var buf = hexBytes(BoseVector.batteryHeadphones) + Array(hexBytes(BoseVector.cnc).prefix(5))
        let f = try BMAPFrame.parseMany(&buf)
        XCTAssertEqual(f.count, 1)
        XCTAssertEqual(f[0].op, .status)
        XCTAssertEqual(f[0].key, .battery)
        XCTAssertEqual(buf.count, 5)
        buf += hexBytes(BoseVector.cnc).dropFirst(5)
        XCTAssertEqual(try BMAPFrame.parseMany(&buf).first?.payload, [0x0A, 0x07, 0x01])
        XCTAssertTrue(buf.isEmpty)
    }

    func testFlagsCarryDeviceAndPort() throws {
        var buf: [UInt8] = [0x02, 0x02, 0x63, 0x01, 0x50]
        let f = try BMAPFrame.parseMany(&buf)[0]
        XCTAssertEqual(f.deviceID, 1)
        XCTAssertEqual(f.port, 2)
        XCTAssertEqual(f.op, .status)
    }

    func testInvalidOperatorEmptiesBuffer() {
        var buf: [UInt8] = [0x02, 0x02, 0x0E, 0x01, 0x50] + hexBytes(BoseVector.cnc)
        XCTAssertThrowsError(try BMAPFrame.parseMany(&buf)) { XCTAssertEqual($0 as? BMAPFrame.ParseError, .invalidOperator(0x0E)) }
        XCTAssertTrue(buf.isEmpty)
    }

    func testBatteryRecords() {
        XCTAssertEqual(boseBattery([0x50, 0xFF, 0xFF, 0x00]), BatteryLevels(main: 80))
        XCTAssertEqual(boseBattery(hexBytes("50 FF FF 01 4B FF FF 02 28 FF FF 03")),
                       BatteryLevels(main: nil, left: 75, right: 80, caseLevel: 40))
        XCTAssertEqual(boseBattery(hexBytes("3C FF FF 04 28 FF FF 03")), BatteryLevels(main: 60, left: nil, right: nil, caseLevel: 40),
                       "combined level only when there is no earbud level")
        XCTAssertEqual(boseBattery([0x2A]), BatteryLevels(main: 42))
        XCTAssertNil(boseBattery([0xFF, 0xFF, 0xFF, 0x00]))
        XCTAssertNil(boseBattery([]))
    }

    func testEQAndSourceParse() {
        let bands = BoseEQBand.parse(hexBytes("F6 0A 05 00 F6 0A 00 01 F6 0A F7 02"))
        XCTAssertEqual(bands?.map(\.value), [5, 0, -9])
        XCTAssertEqual(bands?.first?.min, -10)
        XCTAssertEqual(bands?.first?.max, 10)
        XCTAssertNil(BoseEQBand.parse([1, 2, 3]))
        let s = BoseSource(hexBytes("00 06 01 AA BB CC DD EE FF"))
        XCTAssertEqual(s?.active, 1)
        XCTAssertEqual(s?.mac, [0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF])
        XCTAssertNil(BoseSource([0, 1]))
    }

    func testMacHelpers() {
        XCTAssertEqual(BoseAdapter.macBytes("11:22:33:44:55:66"), [0x11, 0x22, 0x33, 0x44, 0x55, 0x66])
        XCTAssertEqual(BoseAdapter.macBytes("aa-bb-cc-dd-ee-ff"), [0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF])
        XCTAssertNil(BoseAdapter.macBytes("11:22:33"))
        XCTAssertNil(BoseAdapter.macBytes("zz:22:33:44:55:66"))
        XCTAssertEqual(BoseAdapter.macText([0xAA, 0x01, 0, 0, 0, 0x0F]), "AA:01:00:00:00:0F")
    }

    // MARK: Auth allowlist [bose.md "Kimlik doğrulama"]

    func testAllowlist() {
        XCTAssertTrue(BoseAdapter.isAllowed(BoseAdapter.get(.battery)))
        XCTAssertTrue(BoseAdapter.isAllowed(BoseAdapter.startMode(0)))
        XCTAssertTrue(BoseAdapter.isAllowed(BoseAdapter.setEQ(band: 0, value: 1)))
        XCTAssertTrue(BoseAdapter.isAllowed(BoseAdapter.startRouting([1, 2, 3, 4, 5, 6])))
        XCTAssertFalse(BoseAdapter.isAllowed(BMAPFrame(block: 1, function: 5, op: .set, payload: [3])), "CNC SET is auth-gated")
        XCTAssertFalse(BoseAdapter.isAllowed(BMAPFrame(block: 31, function: 3, op: .setGet, payload: [0])))
        XCTAssertFalse(BoseAdapter.isAllowed(BMAPFrame(block: 18, function: 1, op: .get)), "block 18 never, not even GET")
        XCTAssertFalse(BoseAdapter.isAllowed(BMAPFrame(block: 18, function: 2, op: .start)))
        XCTAssertFalse(BoseAdapter.isAllowed(BMAPFrame(block: 1, function: 10, op: .start)))
        XCTAssertFalse(BoseAdapter.isAllowed(BMAPFrame(block: 2, function: 2, op: .status)))
    }

    // MARK: Session (fake transport)

    func makeAdapter(host: FakeHost, clock: @escaping () -> Date = Date.init) -> (BoseAdapter, () -> [[UInt8]]) {
        let device = FakeDevice()
        let identity = DeviceIdentity(name: "Bose QC45", address: device.address, vendorID: nil, productID: nil,
                                      serviceUUIDs: [KnownService.audioSink], isAudio: true)
        let a = BoseAdapter(device: device, identity: identity, host: host,
                            makeBasic: { GenericBluetoothAdapter(device: device, identity: identity, host: $0,
                                                                 routing: FakeRouting(), battery: FakeBattery(),
                                                                 schedule: { _, _ in }, now: { Date() }) },
                            openChannel: { _, _ in })
        a.now = clock
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        return (a, { defer { written = [] }; return written })
    }

    static let startReplies = [BoseVector.batteryHeadphones, BoseVector.modeQuiet, BoseVector.cnc, BoseVector.eq, BoseVector.source]

    func started(_ host: FakeHost, clock: @escaping () -> Date = Date.init) -> (BoseAdapter, () -> [[UInt8]]) {
        let (a, sent) = makeAdapter(host: host, clock: clock)
        a.handleLink(.opened)
        for r in Self.startReplies { a.handleLink(.data(hexBytes(r))) }
        _ = sent()
        return (a, sent)
    }

    func testStartSequenceIsOneRequestAtATime() {
        let host = FakeHost()
        let (a, sent) = makeAdapter(host: host)
        a.handleLink(.opened)
        var all: [[UInt8]] = []
        for r in Self.startReplies {
            let out = sent()
            XCTAssertEqual(out.count, 1)
            all += out
            a.handleLink(.data(hexBytes(r)))
        }
        XCTAssertEqual(all, BoseAdapter.startRequests.map(\.bytes))
        XCTAssertTrue(sent().isEmpty)
        XCTAssertNil(a.inFlight)
        XCTAssertEqual(host.batteries.last, BatteryLevels(main: 80))
        XCTAssertEqual(a.modeIndex, 0)
        XCTAssertEqual(a.cnc?.steps, 10)
        XCTAssertEqual(a.cnc?.current, 7)
        XCTAssertEqual(a.cnc?.enabled, true)
        XCTAssertEqual(a.eq.map(\.value), [5, 0, -9])
        XCTAssertEqual(a.source?.active, 1)
    }

    func testRepliesInOneReadAreAllHandled() {
        let host = FakeHost()
        let (a, sent) = makeAdapter(host: host)
        a.handleLink(.opened)
        _ = sent()
        a.handleLink(.data(hexBytes(BoseVector.batteryEarbuds)))
        XCTAssertEqual(host.batteries.last, BatteryLevels(main: nil, left: 75, right: 80, caseLevel: 40))
        XCTAssertEqual(sent(), [hexBytes(BoseVector.getMode)])
    }

    func testModeStartThenResultRereads() {
        let host = FakeHost()
        let (a, sent) = started(host)
        a.setMode(1)
        XCTAssertEqual(sent(), [hexBytes(BoseVector.startAware)])
        a.handleLink(.data(hexBytes(BoseVector.modeResultEmpty)))
        XCTAssertEqual(sent(), [hexBytes(BoseVector.getMode)], "RESULT without index: read the mode back")
        a.handleLink(.data(hexBytes(BoseVector.modeAware)))
        XCTAssertEqual(a.modeIndex, 1)
        a.setMode(11)
        XCTAssertTrue(sent().isEmpty, "index out of range")
    }

    func testEQWriteUpdatesBands() {
        let host = FakeHost()
        let (a, sent) = started(host)
        a.setEQ(band: 2, value: -10)
        XCTAssertEqual(sent(), [hexBytes(BoseVector.setTrebleMinus10)])
        a.handleLink(.data(hexBytes("01 07 03 0C F6 0A 05 00 F6 0A 00 01 F6 0A F6 02")))
        XCTAssertEqual(a.eq.last?.value, -10)
    }

    func testRoutingThenSourceReread() {
        let host = FakeHost()
        let (a, sent) = started(host)
        a.routeAudio(toMAC: [0x11, 0x22, 0x33, 0x44, 0x55, 0x66])
        XCTAssertEqual(sent(), [hexBytes(BoseVector.routeToMac)])
        a.handleLink(.data(hexBytes(BoseVector.routeResult)))
        XCTAssertEqual(sent(), [hexBytes(BoseVector.getSource)])
        XCTAssertTrue(host.logs.contains { $0.contains("11:22:33:44:55:66") })
        a.routeAudio(toMAC: [1, 2, 3])
        XCTAssertTrue(sent().isEmpty)
    }

    func testAuthErrorBlocksCommandForTheSession() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let (a, sent) = started(host)
        a.routeAudio(toMAC: [0x11, 0x22, 0x33, 0x44, 0x55, 0x66])
        _ = sent()
        a.handleLink(.data(hexBytes(BoseVector.routeAuthError)))
        XCTAssertTrue(a.authBlocked.contains(.routing))
        XCTAssertTrue(sent().isEmpty, "no retry, no workaround")
        a.routeAudio(toMAC: [0x11, 0x22, 0x33, 0x44, 0x55, 0x66])
        XCTAssertTrue(sent().isEmpty)
        XCTAssertTrue(host.logs.contains { $0.contains("[4.12]") && $0.contains("kimlik doğrulaması") })
        assertDiagnosticCode(.bose, "AUTH_REQUIRED")
        a.setMode(0)
        XCTAssertEqual(sent(), [hexBytes(BoseVector.startQuiet)], "other commands keep working")
    }

    func testOtherErrorIsLoggedOnly() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let (a, sent) = started(host)
        a.setMode(2)
        _ = sent()
        a.handleLink(.data(hexBytes("1F 03 04 02 00 01")))
        XCTAssertFalse(a.authBlocked.contains(.mode))
        XCTAssertTrue(host.logs.contains { $0.contains("hata 1") })
        assertDiagnosticCode(.bose, "PROTOCOL_ERROR(1)")
        a.setMode(2)
        XCTAssertEqual(sent().count, 1)
    }

    func testNothingOffTheAllowlistIsEverWritten() {
        let host = FakeHost()
        let (a, sent) = makeAdapter(host: host)
        var all: [[UInt8]] = []
        a.handleLink(.opened)
        for r in Self.startReplies { all += sent(); a.handleLink(.data(hexBytes(r))) }
        a.setMode(3); all += sent(); a.handleLink(.data(hexBytes("1F 03 06 01 03")))
        a.setEQ(band: 1, value: 4); all += sent(); a.handleLink(.data(hexBytes(BoseVector.eq)))
        a.routeAudio(toMAC: [1, 2, 3, 4, 5, 6]); all += sent(); a.handleLink(.data(hexBytes(BoseVector.routeAuthError)))
        a.refreshStatus(); all += sent()
        XCTAssertGreaterThan(all.count, 8)
        for bytes in all {
            var buf = bytes
            let f = try? BMAPFrame.parseMany(&buf).first
            XCTAssertNotNil(f)
            guard let f else { continue }
            XCTAssertNotEqual(f.block, 18, Self.hexString(bytes))
            XCTAssertNotEqual(f.op, .set, Self.hexString(bytes))
            XCTAssertTrue(BoseAdapter.isAllowed(f), Self.hexString(bytes))
        }
    }

    static func hexString(_ b: [UInt8]) -> String { b.map { String(format: "%02X", $0) }.joined(separator: " ") }

    func testUnsolicitedStatusIsHandled() {
        let host = FakeHost()
        let (a, sent) = started(host)
        a.handleLink(.data(hexBytes(BoseVector.modeAware) + hexBytes("02 02 03 04 3C FF FF 00")))
        XCTAssertEqual(a.modeIndex, 1)
        XCTAssertEqual(host.batteries.last, BatteryLevels(main: 60))
        XCTAssertTrue(sent().isEmpty)
    }

    func testUnknownPacketIsIgnored() {
        let host = FakeHost()
        let (a, sent) = started(host)
        a.handleLink(.data(hexBytes("09 09 03 01 01")))
        XCTAssertTrue(sent().isEmpty)
        XCTAssertEqual(a.modeIndex, 0)
        XCTAssertTrue(host.logs.contains { $0.contains("bilinmeyen paket") })
    }

    func testCorruptPacketClearsBufferAndSessionContinues() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let (a, sent) = started(host)
        a.handleLink(.data([0x1F, 0x03, 0x0F, 0x01]))
        XCTAssertTrue(host.logs.contains { $0.contains("bozuk paket") })
        assertDiagnosticCode(.bose, "PARSE")
        a.handleLink(.data(hexBytes(BoseVector.modeAware)))
        XCTAssertEqual(a.modeIndex, 1)
        XCTAssertTrue(sent().isEmpty)
    }

    func testTimeoutMovesOnAndDropsLateHalfPacket() {
        DiagnosticsLog.shared.reset()
        var t = Date(timeIntervalSince1970: 1000)
        let host = FakeHost()
        let (a, sent) = makeAdapter(host: host, clock: { t })
        a.handleLink(.opened)
        _ = sent()   // battery in flight
        a.handleLink(.data([0x02, 0x02, 0x03]))   // half a reply
        t += BoseAdapter.timeout + 1
        a.refreshStatus()
        XCTAssertEqual(sent(), [hexBytes(BoseVector.getMode)])
        XCTAssertTrue(host.logs.contains { $0.contains("[2.2]") && $0.contains("zaman aşımı") })
        assertDiagnosticCode(.bose, "TIMEOUT")
        a.handleLink(.data(hexBytes(BoseVector.modeQuiet)))
        XCTAssertEqual(a.modeIndex, 0, "the stale half packet did not shift this one")
    }

    func testProcessingKeepsWaiting() {
        var t = Date(timeIntervalSince1970: 1000)
        let host = FakeHost()
        let (a, sent) = started(host, clock: { t })
        a.routeAudio(toMAC: [1, 2, 3, 4, 5, 6])
        _ = sent()
        t += BoseAdapter.timeout - 1
        a.handleLink(.data(hexBytes("04 0C 07 00")))
        t += BoseAdapter.timeout - 1
        a.refreshStatus()
        XCTAssertEqual(a.inFlight?.key, .routing, "PROCESSING restarted the wait")
        XCTAssertFalse(host.logs.contains { $0.contains("zaman aşımı") })
        a.handleLink(.data(hexBytes("04 0C 06 07 82 01 02 03 04 05 06")))
        XCTAssertEqual(a.inFlight?.key, .battery, "refresh queued battery and source after routing")
    }

    func testDisconnectRefusesWrites() {
        let host = FakeHost()
        let (a, sent) = started(host)
        a.handleLink(.closed("kapandı"))
        XCTAssertFalse(a.channelOpen)
        a.setMode(1)
        a.setEQ(band: 0, value: 1)
        a.routeAudio(toMAC: [1, 2, 3, 4, 5, 6])
        XCTAssertTrue(sent().isEmpty)
        XCTAssertTrue(host.logs.contains { $0.contains("komut gönderilmedi") })
        a.handleLink(.opened)
        XCTAssertEqual(sent(), [hexBytes(BoseVector.getBattery)], "reopen starts over")
    }

    func testAuthBlockResetsOnReopen() {
        let host = FakeHost()
        let (a, sent) = started(host)
        a.routeAudio(toMAC: [1, 2, 3, 4, 5, 6])
        a.handleLink(.data(hexBytes(BoseVector.routeAuthError)))
        XCTAssertFalse(a.authBlocked.isEmpty)
        a.handleLink(.closed(nil))
        a.handleLink(.opened)
        XCTAssertTrue(a.authBlocked.isEmpty)
        _ = sent()
    }

    // MARK: Matching

    func identity(_ name: String, vendor: UInt16? = nil, isAudio: Bool = true) -> DeviceIdentity {
        DeviceIdentity(name: name, address: "11:22:33:44:55:66", vendorID: vendor, productID: nil,
                       serviceUUIDs: [KnownService.audioSink], isAudio: isAudio)
    }

    func testMatching() {
        XCTAssertEqual(BoseAdapter.matchScore(identity("Bose QC45")), 58)
        XCTAssertEqual(BoseAdapter.matchScore(identity("QuietComfort Ultra", vendor: 0x009E)), 58)
        XCTAssertEqual(BoseAdapter.matchScore(identity("Bose QC45", isAudio: false)), 0)
        XCTAssertEqual(BoseAdapter.matchScore(identity("Acme Buds")), 0)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("Bose NC 700"), experimental: true), .bose)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("Bose NC 700"), experimental: false), .generic)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("Acme Buds"), experimental: true), .generic)
    }
}
