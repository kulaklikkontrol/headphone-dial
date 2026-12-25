// Test vectors: the example packets printed in Google's Fast Pair specification
//   https://developers.google.com/nearby/fast-pair/specifications/extensions/messagestream
//   https://developers.google.com/nearby/fast-pair/specifications/extensions/deviceinformation
//   https://developers.google.com/nearby/fast-pair/specifications/extensions/hearablecontrols
// (pages last updated 2025-08-12, copied 2026-11-19; CC BY 4.0 text / Apache-2.0 samples).
// Nothing here comes from a real device: the adapter is EXPERIMENTAL and untested on hardware.
import XCTest

func hexBytes(_ s: String) -> [UInt8] {
    let clean = s.replacingOccurrences(of: " ", with: "")
    return stride(from: 0, to: clean.count, by: 2).map {
        let start = clean.index(clean.startIndex, offsetBy: $0)
        return UInt8(clean[start..<clean.index(start, offsetBy: 2)], radix: 16)!
    }
}

@MainActor
final class FastPairAdapterTests: XCTestCase {

    // MARK: Frames (spec examples)

    func testModelIDExample() {
        var buf = hexBytes("03010003AABBCC")
        XCTAssertEqual(FastPairMessage.parseMany(&buf), [FastPairMessage(group: 0x03, code: 0x01, data: [0xAA, 0xBB, 0xCC])])
        XCTAssertTrue(buf.isEmpty)
    }

    func testBLEAddressExample() {
        var buf = hexBytes("03020006AABBCCDDEEFF")
        XCTAssertEqual(FastPairMessage.parseMany(&buf).first?.data, hexBytes("AABBCCDDEEFF"))
    }

    func testRingExampleRoundTrips() {
        let ring = FastPairMessage(group: 0x04, code: 0x01, data: [0x01, 0x3C])
        XCTAssertEqual(ring.bytes, hexBytes("04010002013C"))
    }

    func testAckAndNakExamples() {
        var buf = hexBytes("FF0100040401013C") + hexBytes("FF02000401040100")
        let m = FastPairMessage.parseMany(&buf)
        XCTAssertEqual(m.count, 2)
        XCTAssertEqual(m[0].group, FastPairMessage.Group.acknowledgement)
        XCTAssertEqual(m[0].code, FastPairMessage.Acknowledgement.ack)
        XCTAssertEqual(m[0].data, hexBytes("0401013C"))
        XCTAssertEqual(m[1].code, FastPairMessage.Acknowledgement.nak)
        XCTAssertEqual(m[1].data.first, 0x01)          // reason: device busy
    }

    func testPartialFrameWaitsForTheRest() {
        var buf = hexBytes("030300035741")
        XCTAssertTrue(FastPairMessage.parseMany(&buf).isEmpty)
        XCTAssertEqual(buf.count, 6)
        buf += [0x7F] + hexBytes("03040001F0")
        let m = FastPairMessage.parseMany(&buf)
        XCTAssertEqual(m.map(\.code), [0x03, 0x04])
        XCTAssertTrue(buf.isEmpty)
    }

    func testEmptyDataFrame() {
        var buf = hexBytes("08110000")
        XCTAssertEqual(FastPairMessage.parseMany(&buf), [FastPairMessage(group: 0x08, code: 0x11)])
    }

    // MARK: Values

    func testBatteryExample() {
        // "0x57 (87%), 0x41 (65%), 0x7F (unknown)"
        let b = FastPairBattery.levels(hexBytes("57417F"))!
        XCTAssertEqual(b.left, FastPairBattery(level: 87, charging: false))
        XCTAssertEqual(b.right, FastPairBattery(level: 65, charging: false))
        XCTAssertEqual(b.case.level, nil)
    }

    func testBatteryChargingBit() {
        XCTAssertEqual(FastPairBattery(byte: 0xD7), FastPairBattery(level: 87, charging: true))
        XCTAssertNil(FastPairBattery(byte: 0xFF).level)
        XCTAssertNil(FastPairBattery.levels([0x57, 0x41]))
    }

    func testANCExampleOne() {
        // 0x02 0xA8 0xA8 0x20: transparent/off/ANC shown and settable, currently off.
        let s = FastPairANCState(data: hexBytes("02A8A820"))!
        XCTAssertEqual(s.version, 2)
        XCTAssertEqual(s.available, [.transparent, .off, .anc])
        XCTAssertEqual(s.settable, [.transparent, .off, .anc])
        XCTAssertEqual(s.current, .off)
    }

    func testANCExampleTwo() {
        let s = FastPairANCState(data: hexBytes("02A80020"))!
        XCTAssertEqual(s.available, [.transparent, .off, .anc])
        XCTAssertTrue(s.settable.isEmpty)
        XCTAssertEqual(s.current, .off)
        XCTAssertNil(FastPairANCState(data: [0x02, 0xA8, 0x00]))
    }

    /// The hearable-controls page says "Additional data length 0x04" and of the current
    /// state "Only one bit can be set and value of this byte shall be non zero"; bit 3 is reserved (0), and
    /// settable toggles are a subset of the UI toggles. Anything else is not an ANC state.
    static let invalidANCData: [(String, String)] = [
        ("02A8A8", "three bytes"),
        ("02A8A82000", "five bytes (length must be 0x04)"),
        ("02A8A800", "current state zero"),
        ("02A8A8A0", "two current bits (transparent + off)"),
        ("02A8A8C0", "two current bits (transparent + adaptive)"),
        ("02A8A810", "current is the reserved bit"),
        ("02A8A801", "current is an undefined low bit"),
        ("02A8A840", "current mode not among the UI toggles"),
        ("02B8A820", "reserved bit set in the UI toggles"),
        ("02A8B820", "reserved bit set in the settable toggles"),
        ("02A8E820", "settable mode not among the UI toggles"),
        ("02A9A820", "undefined low bit in the UI toggles"),
    ]

    func testInvalidANCDataIsRejected() {
        for (hex, why) in Self.invalidANCData {
            XCTAssertNil(FastPairANCState(data: hexBytes(hex)), why)
        }
        // The spec's third example (four-way, current adaptive) still parses.
        let s = FastPairANCState(data: hexBytes("02E8E840"))
        XCTAssertEqual(s?.current, .adaptive)
        XCTAssertEqual(s?.available, [.transparent, .adaptive, .off, .anc])
    }

    // MARK: Adapter session (no radio)

    func makeAdapter(host: FakeHost, systemBattery: BatteryLevels? = nil) -> FastPairAdapter {
        let device = FakeDevice()
        let battery = FakeBattery()
        battery.levels = systemBattery
        let identity = DeviceIdentity(name: "Acme Buds", address: device.address, vendorID: nil, productID: nil,
                                      serviceUUIDs: [KnownService.audioSink, FastPairAdapter.serviceUUID], isAudio: true)
        return FastPairAdapter(device: device, identity: identity, host: host,
                               makeBasic: { GenericBluetoothAdapter(device: device, identity: identity, host: $0,
                                                                    routing: FakeRouting(), battery: battery,
                                                                    schedule: { _, _ in }, now: { Date() }) },
                               openChannel: { _, _ in })
    }

    func testSessionAsksForANCAndReadsDeviceInformation() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }

        a.handleLink(.opened)
        // Get ANC state and the two MAC-free SASS reads, nothing else.
        XCTAssertEqual(written, [hexBytes("08110000"), hexBytes("07100000"), hexBytes("07210000")])

        a.handleLink(.data(hexBytes("03010003AABBCC") + hexBytes("0303000357417F") + hexBytes("030400")))
        a.handleLink(.data(hexBytes("01F0") + hexBytes("0813000402A8A820")))
        XCTAssertEqual(a.modelID, "AABBCC")
        XCTAssertEqual(a.remainingMinutes, 240)
        XCTAssertEqual(a.anc?.current, .off)
        XCTAssertEqual(host.batteries.last, BatteryLevels(left: 87, right: 65, caseLevel: nil))
        XCTAssertEqual(written.count, 3, "read-only: incoming messages never trigger writes")
        XCTAssertTrue(host.logs.contains { $0.hasPrefix("[Fast Pair, deneysel]") })
    }

    // MARK: SASS (group 0x07, MAC-free reads only)

    func testSASSRepliesAreKeptAsRawHex() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes("071100040102AB00") + hexBytes("0722000180")))
        XCTAssertEqual(a.sassCapability, "01 02 AB 00")
        XCTAssertEqual(a.sassSwitchingPreference, "80")
    }

    /// Disconnecting closes the brand channel first: macOS's older number must not arrive as a new reading.
    func testDisconnectingReportsNoOldMacBattery() {
        for end in [{ $0.disconnect() }, { $0.connectionLost() }, { $0.deactivate() }] as [(FastPairAdapter) -> Void] {
            let host = FakeHost()
            let a = makeAdapter(host: host, systemBattery: BatteryLevels(main: 20))
            a.link.writeOverride = { _ in true }
            a.adapter(a.basic, didUpdateBattery: BatteryLevels(main: 20))
            a.handleLink(.opened)
            a.handleLink(.data(hexBytes("0303000357417F")))
            XCTAssertEqual(host.batteries.last, BatteryLevels(left: 87, right: 65, caseLevel: nil))
            let before = host.batteries.count
            end(a)
            XCTAssertFalse(host.batteries.dropFirst(before).contains(BatteryLevels(main: 20)))
            XCTAssertNil(a.battery)
        }
    }

    func testMacBatteryReturnsWhenTheChannelCloses() {
        let host = FakeHost()
        let mac = BatteryLevels(main: 55)
        let a = makeAdapter(host: host, systemBattery: mac)
        a.link.writeOverride = { _ in true }
        a.connect()
        XCTAssertEqual(host.batteries.last, mac)
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes("03 03 00 03 50 4B 3C") + hexBytes("08 13 00 04 01 E8 E8 08")))
        XCTAssertEqual(host.batteries.last, BatteryLevels(left: 80, right: 75, caseLevel: 60))
        XCTAssertEqual(a.anc?.current, .anc)
        a.handleLink(.closed("test"))
        XCTAssertEqual(host.batteries.last, mac, "no old number once the headphones stopped reporting")
        XCTAssertNil(a.battery)
        XCTAssertNil(a.anc, "the mode may have changed since")
    }

    func testModeNamesAreTranslated() {
        for mode in FastPairANCState.Mode.allCases {
            XCTAssertNotEqual(mode.title, mode.rawValue)
            XCTAssertFalse(mode.title.isEmpty)
        }
        XCTAssertEqual(Set(FastPairANCState.Mode.allCases.map(\.title)).count, 4)
    }

    func testNoMessageThatNeedsTheAccountKeyIsEverSent() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        // The headphones ask for our capability (0x10) and report events: answering would need a MAC.
        a.handleLink(.data(hexBytes("07100000") + hexBytes("0732000101") + hexBytes("0734000411223344")))
        a.refreshStatus()
        a.handleLink(.closed("test"))
        a.handleLink(.opened)
        var buffer = written.flatMap { $0 }
        let sent = FastPairMessage.parseMany(&buffer)
        XCTAssertTrue(buffer.isEmpty)
        XCTAssertFalse(sent.isEmpty)
        for m in sent {
            XCTAssertTrue(m.data.isEmpty, "requests carry no data, so no MAC: \(m)")
            XCTAssertTrue(FastPairMessage.allowedRequests.contains(m), "not an allowed read: \(m)")
            if m.group == FastPairMessage.Group.sass {
                XCTAssertFalse(FastPairMessage.SASS.needsAccountKey.contains(m.code), "account-key message sent: \(m)")
            }
            XCTAssertFalse(m.group == FastPairMessage.Group.hearableControl && m.code == 0x12, "Set ANC needs a MAC")
        }
    }

    func testAllowedRequestsAreOnlyMACFreeReads() {
        XCTAssertEqual(Set(FastPairMessage.allowedRequests.map(\.bytes)),
                       [hexBytes("08110000"), hexBytes("07100000"), hexBytes("07210000")])
        XCTAssertTrue(FastPairMessage.SASS.needsAccountKey.isSuperset(of: [0x12, 0x20, 0x30, 0x31, 0x33, 0x40, 0x41, 0x42, 0x43]))
    }

    func testHeadsetBatteryIsReportedAsOneLevel() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.link.writeOverride = { _ in true }
        a.handleLink(.data(hexBytes("03030003D27F7F")))
        XCTAssertEqual(host.batteries.last, BatteryLevels(main: 82))
    }

    func testNakIsLoggedNotFatal() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.handleLink(.data(hexBytes("FF02000401040100")))
        XCTAssertTrue(host.logs.contains { $0.contains("NAK neden 0x01") })
        assertDiagnosticCode(.fastPair, "NAK(0x01)")
    }

    func testChannelCloseKeepsBasicControls() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.handleLink(.opened)
        a.handleLink(.closed("test"))
        XCTAssertFalse(a.channelOpen)
        XCTAssertEqual(a.capabilities, .basic)
        XCTAssertTrue(host.logs.contains { $0.contains("temel kontroller sürüyor") })
    }

    // MARK: 1.6: time-out, NAK, malformed streams

    func testUnansweredReadsCountAsUnsupported() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)

        clock += 1
        a.handleLink(.data(hexBytes("0813000402A8A820")))   // only the ANC read is answered
        a.refreshStatus()
        XCTAssertTrue(a.unsupported.isEmpty, "inside the time-out")

        clock += FastPairAdapter.timeout
        a.refreshStatus()
        XCTAssertEqual(a.unsupported, ["07 10", "07 21"])
        XCTAssertTrue(host.logs.contains { $0.contains("07 10 yanıtsız kaldı") })
        assertDiagnosticCode(.fastPair, "TIMEOUT")
        XCTAssertFalse(host.logs.contains { $0.contains("08 11 yanıtsız") })
        XCTAssertEqual(written.count, 3, "nothing is retried")

        // A late answer is still used and the read is no longer marked unanswered; a new connection starts clean.
        a.handleLink(.data(hexBytes("0722000180")))
        XCTAssertEqual(a.sassSwitchingPreference, "80")
        XCTAssertEqual(a.unsupported, ["07 10"])
        XCTAssertTrue(host.logs.contains { $0.contains("07 21 geç yanıt verdi") })
        a.handleLink(.closed(nil))
        a.handleLink(.opened)
        XCTAssertTrue(a.unsupported.isEmpty)
    }

    func testSilentLinkTimesOutWithoutARefresh() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        let timers = FakeTimers()
        timers.install(on: a)
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        XCTAssertTrue(a.timerArmed)
        XCTAssertEqual(timers.delays.last, FastPairAdapter.timeout)

        clock += FastPairAdapter.timeout
        timers.fireLast()
        XCTAssertEqual(a.unsupported, ["08 11", "07 10", "07 21"])
        XCTAssertFalse(a.timerArmed, "nothing left to wait for")

        // Reopen: a new timer; a close cancels it and the old one does nothing.
        a.handleLink(.closed(nil))
        a.handleLink(.opened)
        XCTAssertTrue(a.unsupported.isEmpty)
        let open = timers.count - 1
        a.handleLink(.closed(nil))
        XCTAssertFalse(a.timerArmed)
        XCTAssertGreaterThan(timers.cancelled, 0)
        clock += 10
        timers.fire(open)
        XCTAssertTrue(a.unsupported.isEmpty, "no time-out after the channel closed")
    }

    /// (c) end to end with the real main-queue timer: unanswered reads time out with no refresh.
    func testRealTimerExpiresReadsOnASilentLink() {
        let a = makeAdapter(host: FakeHost())
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        a.scheduleTimer = { delay, body in VendorLayerAdapter.mainQueueTimer(0.01) { clock += delay; body() } }
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        XCTAssertTrue(a.timerArmed)
        let done = expectation(description: "reads timed out")
        func poll() {
            if !a.timerArmed { return done.fulfill() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.01, execute: poll)
        }
        poll()
        wait(for: [done], timeout: 5)
        XCTAssertEqual(a.unsupported, ["08 11", "07 10", "07 21"])
    }

    func testOnlyAValidANCReplyAnswersTheRead() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        let timers = FakeTimers()
        timers.install(on: a)
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)

        // Too short for an ANC state: logged, the read keeps waiting and times out.
        clock += 1
        a.handleLink(.data(hexBytes("0813000202A8")))
        XCTAssertNil(a.anc)
        XCTAssertTrue(host.logs.contains { $0.contains("geçersiz ANC yanıtı") })
        XCTAssertTrue(a.timerArmed)
        clock += FastPairAdapter.timeout
        timers.fireLast()
        XCTAssertTrue(a.unsupported.contains("08 11"))

        // The valid reply after the time-out is used and clears the mark.
        a.handleLink(.data(hexBytes("0813000402A8A800")))
        XCTAssertNil(a.anc, "zero current state is not an answer either")
        a.handleLink(.data(hexBytes("0813000402A8A820")))
        XCTAssertNotNil(a.anc)
        XCTAssertFalse(a.unsupported.contains("08 11"))
        XCTAssertTrue(host.logs.contains { $0.contains("08 11 geç yanıt verdi") })
    }

    /// Every malformed 08 13 reply leaves the ANC read waiting, so it times out like an unanswered one.
    func testMalformedANCRepliesDoNotCloseTheRead() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        let timers = FakeTimers()
        timers.install(on: a)
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes("0711000101")))
        a.handleLink(.data(hexBytes("0722000180")))
        clock += 1
        for (hex, why) in Self.invalidANCData {
            let data = hexBytes(hex)
            a.handleLink(.data([0x08, 0x13, UInt8(data.count >> 8), UInt8(data.count & 0xFF)] + data))
            XCTAssertNil(a.anc, why)
            XCTAssertTrue(a.timerArmed, "still waiting after: \(why)")
        }
        XCTAssertEqual(host.logs.filter { $0.contains("geçersiz ANC yanıtı") }.count, Self.invalidANCData.count)
        clock += FastPairAdapter.timeout
        timers.fireLast()
        XCTAssertEqual(a.unsupported, ["08 11"])
        XCTAssertTrue(host.logs.contains { $0.contains("08 11 yanıtsız kaldı") })
        assertDiagnosticCode(.fastPair, "TIMEOUT")
    }

    func testValidReplyInsideTheTimeOutIsNotMarked() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        let timers = FakeTimers()
        timers.install(on: a)
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        clock += 1
        a.handleLink(.data(hexBytes("0813000202A8")))      // invalid first
        a.handleLink(.data(hexBytes("0813000402A8A820")))  // then valid, in time
        a.handleLink(.data(hexBytes("0711000101")))
        a.handleLink(.data(hexBytes("0722000180")))
        XCTAssertFalse(a.timerArmed, "every read answered")
        clock += FastPairAdapter.timeout
        timers.fireLast()
        a.refreshStatus()
        XCTAssertTrue(a.unsupported.isEmpty)
        XCTAssertFalse(host.logs.contains { $0.contains("yanıtsız kaldı") })
    }

    func testNakForAPendingReadMarksItUnsupported() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes("FF020003000811")))       // reason 00 "not supported", 08 11
        XCTAssertEqual(a.unsupported, ["08 11"])
        XCTAssertTrue(host.logs.contains { $0.contains("08 11 desteklenmiyor (NAK)") })
        a.handleLink(.data(hexBytes("FF0200020008")))         // too short: logged only
        a.handleLink(.data(hexBytes("FF020003000301")))       // not something we asked
        XCTAssertEqual(a.unsupported, ["08 11"])
    }

    func testOverlongLengthDropsTheBuffer() {
        DiagnosticsLog.shared.reset()
        var buf = hexBytes("0301 0201") + [UInt8](repeating: 0, count: 8)
        XCTAssertTrue(FastPairMessage.parseMany(&buf).isEmpty)
        XCTAssertTrue(buf.isEmpty, "513 bytes announced: stream out of step")

        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes("03 01 FF FF AA BB")))
        XCTAssertTrue(host.logs.contains { $0.contains("geçersiz uzunluk") })
        assertDiagnosticCode(.fastPair, "PARSE")
        a.handleLink(.data(hexBytes("03010003AABBCC")))
        XCTAssertEqual(a.modelID, "AABBCC", "the next message parses again")
    }

    func testMessageSplitAcrossReads() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes("0303")))
        a.handleLink(.data(hexBytes("0003 57")))
        XCTAssertNil(a.battery)
        a.handleLink(.data(hexBytes("41 7F 0301")))
        XCTAssertEqual(a.battery?.left.level, 87)
        a.handleLink(.data(hexBytes("0003 AABBCC")))
        XCTAssertEqual(a.modelID, "AABBCC")
    }

    func testRepliesMatchTheirRequests() {
        let pairs = FastPairMessage.allowedRequests.compactMap { r in FastPairMessage.reply(to: r).map { "\($0.group) \($0.code)" } }
        XCTAssertEqual(pairs, ["8 19", "7 17", "7 34"])
        XCTAssertNil(FastPairMessage.reply(to: FastPairMessage(group: 0x03, code: 0x01)))
    }

    func testBatteryText() {
        XCTAssertEqual(FastPairAdapterSection.batteryText(FastPairBattery(byte: 0x57)), percentText(87))
        XCTAssertEqual(FastPairAdapterSection.batteryText(FastPairBattery(byte: 0xD7)), percentText(87) + " ⚡︎")
        XCTAssertEqual(FastPairAdapterSection.batteryText(FastPairBattery(byte: 0x7F)), "–")
    }
}
