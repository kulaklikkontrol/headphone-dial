// Test vectors: written by hand on 25.11.2026 from docs/protocols/huawei.md ([FBC] freebuds-client,
// rev c687739, MIT). Frame layout from §2 (5A · length u16 BE · 00 · command u16 BE · TLVs), CRC from
// §3 (CRC16/XMODEM, BE, over everything before it; check value "123456789" = 0x31C3). The CRCs below
// were computed from that formula, not captured from real earbuds. The channel list and the 0x0107
// request are out of scope and not tested. The adapter is EXPERIMENTAL and untested on hardware.
import XCTest

enum FreeBudsVector {
    static let batteryRequest = "5A 00 03 00 01 08 DF 73"                 // §4 0x0108, no TLV
    static let ancRequest = "5A 00 03 00 2B 2A 32 7E"                     // §4 0x2B2A, no TLV
    static let battery85 = "5A 00 06 00 01 08 02 01 55 3A 09"             // one TLV (02, 1, 0x55)
    static let batteryTwoTLV = "5A 00 09 00 01 08 02 01 55 03 01 50 DE D9"   // two TLVs: meaning unknown
    static let ancReply = "5A 00 06 00 2B 2A 01 01 02 DD 77"              // TLV (01, 1, 0x02)
    static let batteryNotification = "5A 00 06 00 01 27 01 01 40 C2 6D"   // §4 0x0127
    static let setANC1 = "5A 00 06 00 2B 04 01 01 01 78 00"               // §4 0x2B04, TLV (01, 1, 0x01)
    static let unknown = "5A 00 06 00 0A 0B 01 01 01 0E 0B"               // command 0x0A0B
}

/// The brand adapters' own switches (Settings > Brands > "Deneysel marka adaptörleri", OFF by default,
/// not inherited from the old single `experimentalAdapters` switch). Shared by the four brand test files.
@MainActor
enum BrandSwitchFixture {
    static let brandKinds: [AdapterKind] = [.huawei, .technics, .jbl, .samsung, .cmf, .redmi, .qcy, .realme]
    static var keys: [String] {
        [ExperimentalAdapters.defaultsKey] + (brandKinds + [.fastPair, .sennheiser]).map { "\(ExperimentalAdapters.defaultsKey).\($0.rawValue)" }
    }

    /// Runs `body` with every experimental switch unset and puts the user's values back afterwards.
    static func withUnsetSwitches(_ body: () throws -> Void) rethrows {
        let saved = keys.map { UserDefaults.standard.object(forKey: $0) }
        keys.forEach(UserDefaults.standard.removeObject(forKey:))
        defer {
            for (k, v) in zip(keys, saved) {
                if let v { UserDefaults.standard.set(v, forKey: k) } else { UserDefaults.standard.removeObject(forKey: k) }
            }
        }
        try body()
    }

    /// Off with nothing set, off when only the old switch is on, on with its own switch alone, and an
    /// explicit OFF wins over the old switch. `other` (another brand's device) stays generic throughout.
    static func assertOwnSwitch(_ kind: AdapterKind, device: DeviceIdentity, other: DeviceIdentity,
                                file: StaticString = #filePath, line: UInt = #line) {
        withUnsetSwitches {
            XCTAssertFalse(ExperimentalAdapters.brandSwitchIsOn(kind), "off with no setting", file: file, line: line)
            XCTAssertEqual(AdapterRegistry.macLayerKind(for: device), .generic, file: file, line: line)

            ExperimentalAdapters.isEnabled = true   // a 1.3 (5) user who turned the old switch on
            XCTAssertFalse(ExperimentalAdapters.brandSwitchIsOn(kind), "old switch is not inherited", file: file, line: line)
            XCTAssertNil(ExperimentalAdapters.adapterType(for: device), file: file, line: line)
            XCTAssertEqual(AdapterRegistry.macLayerKind(for: device), .generic, file: file, line: line)
            XCTAssertTrue(ExperimentalAdapters.isEnabled(.fastPair), "Fast Pair keeps the old switch", file: file, line: line)
            XCTAssertTrue(ExperimentalAdapters.isEnabled(.sennheiser), "Sennheiser keeps the old switch", file: file, line: line)
            ExperimentalAdapters.isEnabled = false

            ExperimentalAdapters.setEnabled(kind, true)
            XCTAssertTrue(ExperimentalAdapters.brandSwitchIsOn(kind), file: file, line: line)
            XCTAssertEqual(AdapterRegistry.macLayerKind(for: device), kind, file: file, line: line)
            XCTAssertEqual(AdapterRegistry.macLayerKind(for: other), .generic, "the other brands stay off", file: file, line: line)
            XCTAssertFalse(ExperimentalAdapters.isEnabled, "the old switch is not touched", file: file, line: line)

            ExperimentalAdapters.setEnabled(kind, false)
            ExperimentalAdapters.isEnabled = true
            XCTAssertEqual(AdapterRegistry.macLayerKind(for: device), .generic, "an explicit OFF wins over the old switch",
                           file: file, line: line)
        }
    }
}

@MainActor
final class HuaweiAdapterTests: XCTestCase {

    override func setUp() {
        super.setUp()
        HuaweiSPPSessions.reset()
    }

    // MARK: Frame / CRC (§2, §3)

    func testCRC16XmodemCheckValue() {
        XCTAssertEqual(HuaweiFrame.crc16(Array("123456789".utf8)), 0x31C3)
    }

    func testEncoding() {
        XCTAssertEqual(HuaweiAdapter.startRequests.map(\.bytes), [FreeBudsVector.batteryRequest, FreeBudsVector.ancRequest].map(hexBytes))
        XCTAssertEqual(HuaweiAdapter.setANC(mode: 1).bytes, hexBytes(FreeBudsVector.setANC1))
        XCTAssertEqual(HuaweiFrame(command: 0x0A0B, tlvs: [HuaweiTLV(type: 1, value: [1])]).bytes, hexBytes(FreeBudsVector.unknown))
    }

    func testDecodingRoundTrip() {
        for v in [FreeBudsVector.battery85, FreeBudsVector.batteryTwoTLV, FreeBudsVector.ancReply,
                  FreeBudsVector.batteryNotification, FreeBudsVector.setANC1, FreeBudsVector.unknown] {
            var buf = hexBytes(v)
            var issues: [HuaweiFrame.ParseIssue] = []
            let frames = HuaweiFrame.parseMany(&buf, issues: &issues)
            XCTAssertEqual(frames.count, 1, v)
            XCTAssertEqual(frames.first?.bytes, hexBytes(v), v)
            XCTAssertTrue(issues.isEmpty)
            XCTAssertTrue(buf.isEmpty)
        }
    }

    func testBadCRCIsDroppedAndTheNextFrameStillParses() {
        var bad = hexBytes(FreeBudsVector.battery85)
        bad[bad.count - 1] ^= 0xFF
        var buf = hexBytes("00 13") + bad + hexBytes(FreeBudsVector.ancReply)
        var issues: [HuaweiFrame.ParseIssue] = []
        let frames = HuaweiFrame.parseMany(&buf, issues: &issues)
        XCTAssertEqual(issues, [.badCRC])
        XCTAssertEqual(frames.map(\.command), [HuaweiFrame.Command.ancState])
        XCTAssertTrue(buf.isEmpty)
    }

    func testFalseStartInsideGarbageDoesNotSwallowAGoodFrame() {
        // "5A 00 05" looks like a header whose length reaches into the good frame; the CRC fails, the
        // parser moves one byte on and finds the real 5A.
        var buf = hexBytes("5A 00 05") + hexBytes(FreeBudsVector.battery85)
        var issues: [HuaweiFrame.ParseIssue] = []
        let frames = HuaweiFrame.parseMany(&buf, issues: &issues)
        XCTAssertEqual(frames.map(\.command), [HuaweiFrame.Command.battery])
        XCTAssertEqual(issues, [.badCRC])
    }

    func testBrokenTLVIsReported() {
        // TLV says 2 bytes, only 1 follows; CRC is valid for these bytes.
        var head = hexBytes("5A 00 06 00 01 08 02 02 55")
        let crc = HuaweiFrame.crc16(head)
        head += [UInt8(crc >> 8), UInt8(crc & 0xFF)]
        var buf = head + hexBytes(FreeBudsVector.ancReply)
        var issues: [HuaweiFrame.ParseIssue] = []
        let frames = HuaweiFrame.parseMany(&buf, issues: &issues)
        XCTAssertEqual(issues, [.badTLV])
        XCTAssertEqual(frames.map(\.command), [HuaweiFrame.Command.ancState])
        XCTAssertNil(HuaweiFrame.parseTLVs([0x01]))
        XCTAssertEqual(HuaweiFrame.parseTLVs([]), [])
    }

    func testPartialFrameIsKeptUntilComplete() {
        let whole = hexBytes(FreeBudsVector.battery85)
        var buf = Array(whole.prefix(5))
        var issues: [HuaweiFrame.ParseIssue] = []
        XCTAssertTrue(HuaweiFrame.parseMany(&buf, issues: &issues).isEmpty)
        XCTAssertEqual(buf, Array(whole.prefix(5)))
        buf += whole.dropFirst(5)
        XCTAssertEqual(HuaweiFrame.parseMany(&buf, issues: &issues).count, 1)
        XCTAssertTrue(issues.isEmpty)
    }

    func testTooShortLengthIsSkipped() {
        var buf = hexBytes("5A 00 02 00 01") + hexBytes(FreeBudsVector.ancReply)
        var issues: [HuaweiFrame.ParseIssue] = []
        XCTAssertEqual(HuaweiFrame.parseMany(&buf, issues: &issues).map(\.command), [HuaweiFrame.Command.ancState])
    }

    // MARK: Session (fake transport, manual clock)

    var clock = ManualScheduler()

    func makeAdapter(host: FakeHost, name: String = "HUAWEI FreeBuds Pro 5", battery: FakeBattery? = nil,
                     openChannel: @escaping (BluetoothDeviceHandle, RFCOMMLink) -> Void = { _, _ in }) -> HuaweiAdapter {
        let battery = battery ?? FakeBattery()
        let device = FakeDevice()
        let identity = DeviceIdentity(name: name, address: device.address, vendorID: nil, productID: nil,
                                      serviceUUIDs: [KnownService.audioSink], isAudio: true)
        let a = HuaweiAdapter(device: device, identity: identity, host: host,
                              makeBasic: { GenericBluetoothAdapter(device: device, identity: identity, host: $0,
                                                                   routing: FakeRouting(), battery: battery,
                                                                   schedule: { _, _ in }, now: { Date() }) },
                              openChannel: openChannel)
        let clock = self.clock
        a.schedule = { clock.schedule($0, $1) }
        return a
    }

    func testStartSequenceBatteryThenANC() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        XCTAssertEqual(written, [hexBytes(FreeBudsVector.batteryRequest)], "one request at a time")
        a.handleLink(.data(hexBytes(FreeBudsVector.battery85)))
        XCTAssertTrue(host.logs.contains { $0.contains("pil yanıtı 02:55") }, "logged raw")
        XCTAssertFalse(host.batteries.contains { $0.main == 85 || $0.left == 85 || $0.right == 85 },
                       "TLV types are undocumented: no battery from the headphones")
        XCTAssertEqual(written.last, hexBytes(FreeBudsVector.ancRequest))
        a.handleLink(.data(hexBytes(FreeBudsVector.ancReply)))
        XCTAssertTrue(host.logs.contains { $0.contains("ANC durumu 01:02") })
        XCTAssertNil(a.inFlight)
        XCTAssertEqual(written.count, 2)
    }

    func testNoTLVIsPublishedAsBattery() {
        for vector in [FreeBudsVector.battery85, FreeBudsVector.batteryTwoTLV] {
            let host = FakeHost()
            let a = makeAdapter(host: host)
            a.link.writeOverride = { _ in true }
            a.handleLink(.opened)
            a.handleLink(.data(hexBytes(vector)))
            XCTAssertTrue(host.batteries.allSatisfy { $0.isEmpty }, vector)
            XCTAssertTrue(host.logs.contains { $0.contains("pil macOS'tan gösteriliyor") }, vector)
            XCTAssertEqual(a.inFlight?.command, HuaweiFrame.Command.ancState, "the answer still advances the queue")
        }
    }

    func testBatteryComesFromMacOS() {
        let host = FakeHost()
        let mac = FakeBattery()
        mac.levels = BatteryLevels(main: nil, left: 40, right: 45, caseLevel: nil)
        let a = makeAdapter(host: host, battery: mac)
        a.link.writeOverride = { _ in true }
        a.connect()   // generic layer connects and reads macOS's battery
        XCTAssertEqual(host.batteries.last, mac.levels)
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(FreeBudsVector.battery85)))
        XCTAssertEqual(host.batteries.last, mac.levels, "the headphones' reply does not replace macOS's battery")
        a.handleLink(.closed("bağlantı koptu"))
        XCTAssertEqual(host.batteries.last, mac.levels)
    }

    func testNotificationAndUnknownDoNotAdvanceTheQueue() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(FreeBudsVector.batteryNotification)))
        a.handleLink(.data(hexBytes(FreeBudsVector.unknown)))
        XCTAssertEqual(written.count, 1)
        XCTAssertEqual(a.inFlight?.command, HuaweiFrame.Command.battery)
        XCTAssertTrue(host.batteries.allSatisfy { $0.isEmpty })
        XCTAssertTrue(host.logs.contains { $0.contains("pil bildirimi") })
    }

    func testCorruptReplyIsCountedAndNoDuplicateWhileWaiting() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        var bad = hexBytes(FreeBudsVector.battery85)
        bad[8] = 0x56   // payload changed, CRC not
        a.handleLink(.data(bad))
        XCTAssertEqual(a.droppedFrames, 1)
        assertDiagnosticCode(.huawei, "PARSE")
        for _ in 0..<5 { a.refreshStatus() }   // before the timeout: the request is still in flight
        XCTAssertEqual(written.count, 1, "no duplicate request while one is in flight")
        a.handleLink(.data(hexBytes(FreeBudsVector.battery85)))
        a.handleLink(.data(hexBytes(FreeBudsVector.ancReply)))
        a.refreshStatus()
        a.refreshStatus()
        XCTAssertEqual(written.map { VendorLayerAdapter.hex($0) },
                       [FreeBudsVector.batteryRequest, FreeBudsVector.ancRequest, FreeBudsVector.batteryRequest])
    }

    // MARK: Reply timeout (manual clock)

    func testUnansweredRequestTimesOutAndTheNextGoesOut() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        clock.advance(HuaweiAdapter.responseTimeout - 1)
        XCTAssertEqual(a.inFlight?.command, HuaweiFrame.Command.battery, "not yet")
        XCTAssertEqual(written.count, 1)
        clock.advance(1)
        XCTAssertEqual(a.inFlight?.command, HuaweiFrame.Command.ancState, "battery request dropped")
        XCTAssertEqual(written.map { VendorLayerAdapter.hex($0) }, [FreeBudsVector.batteryRequest, FreeBudsVector.ancRequest])
        XCTAssertEqual(a.missedReplies, 1)
        XCTAssertTrue(host.logs.contains { $0.contains("yanıt gelmedi") })
        assertDiagnosticCode(.huawei, "TIMEOUT")
        a.handleLink(.data(hexBytes(FreeBudsVector.ancReply)))
        XCTAssertNil(a.inFlight)
        XCTAssertEqual(a.missedReplies, 0, "an answer resets the count")
        a.refreshStatus()
        XCTAssertEqual(written.last, hexBytes(FreeBudsVector.batteryRequest), "inFlight was freed, refresh asks again")
    }

    func testSilentHeadphonesCloseTheVendorChannel() {
        let host = FakeHost()
        var opened: [RFCOMMLink] = []
        let a = makeAdapter(host: host, openChannel: HuaweiAdapter.singleSession { _, link in opened.append(link) })
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.adapter(a.basic, didChange: .connected)
        XCTAssertEqual(opened.count, 1)
        a.handleLink(.opened)
        for _ in 0..<HuaweiAdapter.maxMissedReplies {   // the poll keeps a request queued
            a.refreshStatus()
            clock.advance(HuaweiAdapter.responseTimeout)
        }
        XCTAssertTrue(a.gaveUp)
        XCTAssertFalse(a.channelOpen)
        XCTAssertNil(a.inFlight)
        XCTAssertTrue(host.logs.contains { $0.contains("istek yanıtsız kaldı") })
        XCTAssertFalse(HuaweiSPPSessions.isHeld(a.identity.address), "the SPP session is released")
        let count = written.count
        a.refreshStatus()
        clock.advance(60)
        XCTAssertEqual(written.count, count, "nothing more is sent")
        XCTAssertEqual(clock.pendingCount, 0)
    }

    func testTimerFromAnsweredRequestDoesNothing() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        clock.advance(HuaweiAdapter.responseTimeout - 1)
        a.handleLink(.data(hexBytes(FreeBudsVector.battery85)))   // answered just in time; ANC goes out
        clock.advance(1)   // the battery timer fires: stale
        XCTAssertEqual(a.inFlight?.command, HuaweiFrame.Command.ancState)
        XCTAssertEqual(a.missedReplies, 0)
        XCTAssertEqual(written.count, 2)
    }

    func testTimerAfterLinkLossDoesNothing() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.closed("bağlantı koptu"))
        XCTAssertNil(a.inFlight, "session ended: nothing in flight")
        clock.advance(HuaweiAdapter.responseTimeout * 2)
        XCTAssertEqual(written.count, 1)
        XCTAssertEqual(a.missedReplies, 0)
    }

    func testClosedChannelStopsWritesAndReopenRestarts() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.closed("bağlantı koptu"))
        a.refreshStatus()
        XCTAssertEqual(written.count, 1)
        XCTAssertTrue(host.logs.contains { $0.contains("temel kontroller sürüyor") })
        a.handleLink(.opened)
        XCTAssertEqual(written.last, hexBytes(FreeBudsVector.batteryRequest))
        XCTAssertEqual(written.count, 2)
    }

    // MARK: Single SPP session (§1)

    func testOnlyOneSPPSessionPerDevice() {
        var opened: [RFCOMMLink] = []
        let opener = HuaweiAdapter.singleSession { _, link in opened.append(link) }
        let hostA = FakeHost(), hostB = FakeHost()
        let a = makeAdapter(host: hostA, openChannel: opener)
        let b = makeAdapter(host: hostB, openChannel: opener)
        a.adapter(a.basic, didChange: .connected)
        b.adapter(b.basic, didChange: .connected)
        XCTAssertEqual(opened.count, 1)
        XCTAssertTrue(opened.first === a.link)
        XCTAssertTrue(hostB.logs.contains { $0.contains("başka bir SPP oturumu açık") })
        XCTAssertTrue(HuaweiSPPSessions.isHeld(a.identity.address))
    }

    func testSessionIsReleasedOnCloseDisconnectAndLoss() {
        let releases: [@MainActor (HuaweiAdapter) -> Void] = [
            { $0.handleLink(.closed(nil)) },
            { $0.disconnect() },
            { $0.connectionLost() },
            { $0.deactivate() },
            { $0.adapter($0.basic, didChange: .disconnected(nil)) },
        ]
        for (n, release) in releases.enumerated() {
            HuaweiSPPSessions.reset()
            var opened: [RFCOMMLink] = []
            let opener = HuaweiAdapter.singleSession { _, link in opened.append(link) }
            let a = makeAdapter(host: FakeHost(), openChannel: opener)
            a.adapter(a.basic, didChange: .connected)
            XCTAssertTrue(HuaweiSPPSessions.isHeld(a.identity.address), "case \(n)")
            release(a)
            XCTAssertFalse(HuaweiSPPSessions.isHeld(a.identity.address), "case \(n)")
            let b = makeAdapter(host: FakeHost(), openChannel: opener)
            b.adapter(b.basic, didChange: .connected)
            XCTAssertEqual(opened.count, 2, "case \(n): a second session may open after release")
        }
    }

    func testReleaseByOtherLinkDoesNotFreeTheSession() {
        let a = makeAdapter(host: FakeHost(), openChannel: HuaweiAdapter.singleSession { _, _ in })
        let b = makeAdapter(host: FakeHost(), openChannel: HuaweiAdapter.singleSession { _, _ in })
        a.adapter(a.basic, didChange: .connected)
        b.adapter(b.basic, didChange: .connected)
        b.disconnect()   // b never held it
        XCTAssertTrue(HuaweiSPPSessions.isHeld(a.identity.address))
    }

    // MARK: Routing

    func identity(_ name: String, services: Set<String> = [KnownService.audioSink], isAudio: Bool = true) -> DeviceIdentity {
        DeviceIdentity(name: name, address: "11:22:33:44:55:66", vendorID: nil, productID: nil, serviceUUIDs: services, isAudio: isAudio)
    }

    func testRouting() {
        BrandSwitchFixture.withUnsetSwitches { routing() }
    }

    private func routing() {
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("HUAWEI FreeBuds Pro 5"), experimental: true), .huawei)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("FreeBuds Pro 5 (A1)"), experimental: true), .huawei)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("HUAWEI FreeBuds Pro 5"), experimental: false), .generic)
        for unsourced in ["HUAWEI FreeBuds Pro 3", "HUAWEI FreeBuds Pro 4", "FreeBuds 5i", "HUAWEI FreeBuds 6",
                          "HUAWEI FreeClip", "FreeBuds Pro 50", "HUAWEI FreeBuds Pro"] {
            XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity(unsourced, services: [HuaweiAdapter.serviceUUID]), experimental: true),
                           .generic, "\(unsourced): no source in huawei.md, generic layer only")
        }
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("Some Speaker", services: [HuaweiAdapter.serviceUUID]), experimental: true),
                       .generic, "SPP alone does not mean Huawei")
        XCTAssertEqual(HuaweiAdapter.matchScore(identity("FreeBuds Pro 5", services: [HuaweiAdapter.serviceUUID])), 60)
        XCTAssertEqual(HuaweiAdapter.matchScore(identity("FreeBuds Pro 5")), 55)
        XCTAssertEqual(HuaweiAdapter.matchScore(identity("FreeBuds Pro 5", isAudio: false)), 0)
        XCTAssertEqual(SupportBadge.current(adapterKind: .huawei, isHardwareTested: false), .experimental)
    }

    func testOwnSwitchIsOffByDefaultAndNotInherited() {
        BrandSwitchFixture.assertOwnSwitch(.huawei, device: identity("HUAWEI FreeBuds Pro 5"), other: identity("Technics EAH-AZ100"))
    }
}
