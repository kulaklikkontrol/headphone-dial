// Test vectors: verbatim captures published in github.com/skurtz97/momentum-anc
// docs/protocol.md, commit cc9d4a1 (MIT), "Commands this app uses" table, recorded by that author
// on their own MOMENTUM 4 (model "M4AEBT PRIDE", firmware 3.38.3) over RFCOMM. Read 19.11.2026.
// Where the source prints only a reply payload, the header around it is built from the frame
// layout in the same document and marked "payload from capture". Error frames are built from the
// documented form (command | 0x0180, codes 0x05 / 0x83 from github.com/DanSmith888/omarchy-momentum4
// PROTOCOL.md, MIT) and marked "documented form". None of these bytes come from our own device;
// the adapter is EXPERIMENTAL and untested on hardware.
import SwiftUI
import XCTest

/// Captures from skurtz97/momentum-anc docs/protocol.md (commit cc9d4a1), copied byte for byte.
enum M4Capture {
    static let batteryRequest = "FF 03 00 00 04 95 06 03"
    static let batteryReply = "FF 03 00 01 04 95 07 03 5A"            // 90 %
    static let setANCOn = "FF 03 00 01 04 95 1A 04 01"
    static let setANCAck = "FF 03 00 00 04 95 1B 04"
    static let setAdaptiveOn = "FF 03 00 02 04 95 1A 00 03 01"
    static let noiseModesPayload = "01 02 02 00 03 01"                // anti-wind auto, transparency off, adaptive on
    static let noiseModesTransparencyOn = "01 02 02 01 03 01"         // after SET 1A00 [02 01]
    static let firmwareRequest = "FF 03 00 00 04 95 12 01"
    static let firmwarePayload = "00 03 00 26 00 03"                  // 3.38.3
    static let modelPayload = "4D 34 41 45 42 54 20 50 52 49 44 45 00" // "M4AEBT PRIDE"
    static let bassBoostOnPayload = "01"
    static let setEQBand0 = "FF 03 00 02 04 95 10 01 00 E2"           // band 0, −3 dB
    static let eqBandReply = "FF 03 00 01 04 95 11 02 E2"

    /// A reply frame around a payload the source prints on its own.
    static func reply(to command: UInt16, _ payloadHex: String) -> [UInt8] {
        GaiaFrame(command: command | GaiaFrame.responseBit, payload: hexBytes(payloadHex)).bytes
    }
}

/// Stands in for `VendorLayerAdapter.scheduleTimer`: keeps every timer so a test can run it by hand.
@MainActor
final class FakeTimers {
    private(set) var delays: [TimeInterval] = []
    private var bodies: [@MainActor () -> Void] = []
    private(set) var cancelled = 0

    func install(on adapter: VendorLayerAdapter) {
        adapter.scheduleTimer = { [unowned self] delay, body in
            self.delays.append(delay)
            self.bodies.append(body)
            return { self.cancelled += 1 }
        }
    }
    /// Runs the newest timer, as the main queue would once its delay passed.
    func fireLast() { bodies.last?() }
    /// Runs an older timer (one that was replaced or cancelled).
    func fire(_ index: Int) { bodies[index]() }
    var count: Int { bodies.count }
}

@MainActor
final class SennheiserAdapterTests: XCTestCase {

    // MARK: Frames (captures)

    func testRequestsMatchCaptures() {
        XCTAssertEqual(GaiaFrame(command: GaiaFrame.Command.getBattery).bytes, hexBytes(M4Capture.batteryRequest))
        XCTAssertEqual(GaiaFrame(command: GaiaFrame.Command.getFirmware).bytes, hexBytes(M4Capture.firmwareRequest))
        XCTAssertEqual(SennheiserAdapter.setANC(true).bytes, hexBytes(M4Capture.setANCOn))
        XCTAssertEqual(GaiaFrame(command: GaiaFrame.Command.setNoiseMode, payload: [3, 1]).bytes, hexBytes(M4Capture.setAdaptiveOn))
        XCTAssertEqual(SennheiserAdapter.setEQBand(0, gain: -30).bytes, hexBytes(M4Capture.setEQBand0))
        XCTAssertEqual(SennheiserAdapter.getEQBand(2).bytes, hexBytes("FF 03 00 01 04 95 10 02 02"))
    }

    func testEQRangeFromCapture() {
        XCTAssertEqual(SennheiserEQRange(payload: hexBytes("05 C4 3C 00 00")), SennheiserEQRange(bands: 5, min: -60, max: 60))
        XCTAssertNil(SennheiserEQRange(payload: hexBytes("05 C4")), "short")
        XCTAssertNil(SennheiserEQRange(payload: hexBytes("00 C4 3C")), "no bands")
        XCTAssertNil(SennheiserEQRange(payload: hexBytes("09 C4 3C")), "more bands than both sources index")
        XCTAssertNil(SennheiserEQRange(payload: hexBytes("05 3C C4")), "min above max")
    }

    func testNoiseModeWriteIsTheFullTable() {
        let modes = SennheiserNoiseModes(antiWind: .auto, transparency: true, adaptive: true)
        XCTAssertEqual(SennheiserAdapter.setNoiseModes(modes)?.payload, hexBytes("01 02 02 01 03 01"))
        XCTAssertNil(SennheiserAdapter.setNoiseModes(SennheiserNoiseModes(transparency: true)), "partial table never sent")
    }

    func testAllowlist() {
        typealias C = GaiaFrame.Command
        let allowed: [GaiaFrame] = SennheiserAdapter.startRequests + [
            SennheiserAdapter.setANC(false), SennheiserAdapter.setBassBoost(true),
            SennheiserAdapter.setEQBand(4, gain: 60), SennheiserAdapter.getEQBand(0),
            SennheiserAdapter.setNoiseModes(SennheiserNoiseModes(antiWind: .off, transparency: false, adaptive: false))!,
        ]
        XCTAssertTrue(allowed.allSatisfy { SennheiserAdapter.isAllowed($0) })
        let rejected: [GaiaFrame] = [
            GaiaFrame(command: 0x0607),                                   // 0x06xx device command
            GaiaFrame(command: 0x0600, payload: [0, 0, 1]),               // auto power-off write
            GaiaFrame(command: C.getBattery, payload: [0]),               // GET with a payload
            GaiaFrame(command: C.setANC, payload: [2]),
            GaiaFrame(command: C.setANC, payload: []),
            GaiaFrame(command: C.setEQBand, payload: [0]),                // band reset form
            SennheiserAdapter.setEQBand(5, gain: 0),                      // band 5 does not exist
            SennheiserAdapter.setEQBand(0, gain: 61),                     // above the reported max
            SennheiserAdapter.getEQBand(5),
            GaiaFrame(command: C.setNoiseMode, payload: [3, 1]),          // single pair
            GaiaFrame(command: C.setNoiseMode, payload: [1, 3, 2, 0, 3, 0]), // anti-wind 3 unknown
            GaiaFrame(vendor: 0x000A, command: C.getBattery, payload: []),
        ]
        for f in rejected { XCTAssertFalse(SennheiserAdapter.isAllowed(f), SennheiserAdapter.hex(f.bytes)) }
        XCTAssertFalse(SennheiserAdapter.isAllowed(SennheiserAdapter.getEQBand(3), eqRange: SennheiserEQRange(bands: 3, min: -60, max: 60)))
    }

    func testOversizedLengthResyncs() {
        // A length above the largest payload is not a frame start: skip it and find the next one.
        var buf = hexBytes("FF 03 01 00 04 95") + hexBytes(M4Capture.batteryReply)
        XCTAssertEqual(GaiaFrame.parseMany(&buf).first?.payload, [0x5A])
        XCTAssertTrue(buf.isEmpty)
    }

    func testCapturedRepliesParse() {
        var buf = hexBytes(M4Capture.batteryReply) + hexBytes(M4Capture.setANCAck) + hexBytes(M4Capture.eqBandReply)
        let f = GaiaFrame.parseMany(&buf)
        XCTAssertEqual(f.count, 3)
        XCTAssertTrue(buf.isEmpty)
        XCTAssertTrue(f.allSatisfy { $0.vendor == GaiaFrame.sennheiser && $0.isResponse && !$0.isError && !$0.isNotification })
        XCTAssertEqual(f.map(\.requestCommand), [GaiaFrame.Command.getBattery, GaiaFrame.Command.setANC, 0x1002])
        XCTAssertEqual(f[0].payload, [0x5A])
        XCTAssertEqual(f[1].payload, [])
        XCTAssertEqual(Int8(bitPattern: f[2].payload[0]), -30, "gain in dB × 10")
    }

    func testCapturedSetRequestRoundTrips() {
        var buf = hexBytes(M4Capture.setEQBand0)
        let f = GaiaFrame.parseMany(&buf)
        XCTAssertEqual(f, [GaiaFrame(command: 0x1001, payload: [0x00, 0xE2])])
        XCTAssertEqual(f.first?.bytes, hexBytes(M4Capture.setEQBand0))
    }

    func testNoiseModesFromCaptures() {
        XCTAssertEqual(SennheiserNoiseModes(payload: hexBytes(M4Capture.noiseModesPayload)),
                       SennheiserNoiseModes(antiWind: .auto, transparency: false, adaptive: true))
        XCTAssertEqual(SennheiserNoiseModes(payload: hexBytes(M4Capture.noiseModesTransparencyOn))?.transparency, true)
        XCTAssertNil(SennheiserNoiseModes(payload: [0x01]))
        XCTAssertNil(SennheiserNoiseModes(payload: []))
        XCTAssertEqual(SennheiserNoiseModes(payload: [0x01, 0x09, 0x02, 0x05]), SennheiserNoiseModes(), "unknown values skipped")
    }

    func testErrorAndNotificationForms() {
        // documented form: error = command | 0x0180 (+ code), notification = command | 0x0080
        var buf = hexBytes("FF03 0001 0495 1B85 05") + hexBytes("FF03 0001 0495 0682 01")
        let f = GaiaFrame.parseMany(&buf)
        XCTAssertEqual(f.count, 2)
        XCTAssertTrue(f[0].isError)
        XCTAssertFalse(f[0].isResponse)
        XCTAssertEqual(f[0].requestCommand, GaiaFrame.Command.getANC)
        XCTAssertTrue(f[1].isNotification)
        XCTAssertFalse(f[1].isResponse || f[1].isError)
    }

    func testResyncsAfterGarbage() {
        var buf = hexBytes("00 12 34") + hexBytes(M4Capture.batteryReply)
        XCTAssertEqual(GaiaFrame.parseMany(&buf), [GaiaFrame(command: 0x0703, payload: [0x5A])])
        XCTAssertTrue(buf.isEmpty)
    }

    func testCaptureSplitAcrossReads() {
        let reply = hexBytes(M4Capture.batteryReply)
        var buf = [0x01, 0x02] + Array(reply.prefix(6))
        XCTAssertTrue(GaiaFrame.parseMany(&buf).isEmpty)
        XCTAssertEqual(buf, Array(reply.prefix(6)), "garbage dropped, frame start kept")
        buf += reply.dropFirst(6)
        XCTAssertEqual(GaiaFrame.parseMany(&buf).first?.payload, [0x5A])
    }

    // MARK: Session (no radio)

    func makeAdapter(host: FakeHost, name: String = "MOMENTUM 4") -> SennheiserAdapter {
        let device = FakeDevice()
        let identity = DeviceIdentity(name: name, address: device.address, vendorID: nil, productID: nil,
                                      serviceUUIDs: [KnownService.audioSink], isAudio: true)
        return SennheiserAdapter(device: device, identity: identity, host: host,
                                 makeBasic: { GenericBluetoothAdapter(device: device, identity: identity, host: $0,
                                                                      routing: FakeRouting(), battery: FakeBattery(),
                                                                      schedule: { _, _ in }, now: { Date() }) },
                                 openChannel: { _, _ in })
    }

    /// Replies to `startRequests`, in order, built from the captures.
    static let capturedStartReplies: [[UInt8]] = [
        M4Capture.reply(to: GaiaFrame.Command.getModel, M4Capture.modelPayload),         // payload from capture
        M4Capture.reply(to: GaiaFrame.Command.getFirmware, M4Capture.firmwarePayload),   // payload from capture
        hexBytes(M4Capture.batteryReply),                                                // full capture
        M4Capture.reply(to: GaiaFrame.Command.getANC, "01"),                             // "readback follows the write"
        M4Capture.reply(to: GaiaFrame.Command.getNoiseModes, M4Capture.noiseModesPayload), // payload from capture
        M4Capture.reply(to: GaiaFrame.Command.getBassBoost, M4Capture.bassBoostOnPayload), // payload from capture
        M4Capture.reply(to: GaiaFrame.Command.getEQRange, "05 C4 3C 00 00"),            // payload from capture
    ] + (0..<5).map { _ in hexBytes(M4Capture.eqBandReply) }                            // full capture, per band

    static let startWrites: [[UInt8]] = SennheiserAdapter.startRequests.map(\.bytes)
        + (0..<5).map { SennheiserAdapter.getEQBand(UInt8($0)).bytes }

    func open(_ a: SennheiserAdapter) {
        a.handleLink(.opened)
        for r in Self.capturedStartReplies { a.handleLink(.data(r)) }
    }

    func testStartSequenceIsOneRequestAtATime() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }

        a.handleLink(.opened)
        XCTAssertEqual(written, [SennheiserAdapter.startRequests[0].bytes])

        // A notification (charging push) does not advance the queue.
        a.handleLink(.data(hexBytes("FF03 0001 0495 0682 01")))
        XCTAssertEqual(written.count, 1)

        for r in Self.capturedStartReplies { a.handleLink(.data(r)) }
        XCTAssertEqual(written, Self.startWrites)
        XCTAssertEqual(written[2], hexBytes(M4Capture.batteryRequest))
        XCTAssertEqual(a.eqRange, SennheiserEQRange(bands: 5, min: -60, max: 60))
        XCTAssertEqual(a.eq, [-30, -30, -30, -30, -30])
        XCTAssertNil(a.inFlight)
        XCTAssertEqual(a.model, "M4AEBT PRIDE")
        XCTAssertEqual(a.firmware, "3.38.3")
        XCTAssertEqual(a.battery, 90)
        XCTAssertEqual(a.vendorBattery, BatteryLevels(main: 90))
        XCTAssertEqual(host.batteries.last, BatteryLevels(main: 90))
        XCTAssertEqual(a.ancOn, true)
        XCTAssertEqual(a.noiseModes, SennheiserNoiseModes(antiWind: .auto, transparency: false, adaptive: true))
        XCTAssertEqual(a.bassBoost, true)
        XCTAssertTrue(host.logs.allSatisfy { !$0.contains("[Sennheiser") || $0.hasPrefix("[Sennheiser, deneysel]") })
    }

    func testErrorReplyAdvancesAndIsLogged() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.data(GaiaFrame(command: GaiaFrame.Command.getModel | GaiaFrame.errorBits, payload: [0x05]).bytes))
        XCTAssertEqual(written.count, 2)
        XCTAssertNil(a.model)
        XCTAssertTrue(host.logs.contains { $0.contains("0x1206 hata") && $0.contains("0x05") })
        assertDiagnosticCode(.sennheiser, "PROTOCOL_ERROR(0x05)")
    }

    func testNothingIsSetWithoutTheUser() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        open(a)
        a.refreshStatus()
        let setCommands: Set<UInt16> = [GaiaFrame.Command.setANC, GaiaFrame.Command.setBassBoost,
                                        GaiaFrame.Command.setNoiseMode, GaiaFrame.Command.setEQBand]
        var all = written.flatMap { $0 }
        let frames = GaiaFrame.parseMany(&all)
        XCTAssertEqual(frames.count, written.count)
        XCTAssertTrue(frames.allSatisfy { !setCommands.contains($0.command) && SennheiserAdapter.isAllowed($0) },
                      "only allowlisted reads")
    }

    func testEachWriteIsFollowedByItsRead() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        open(a)
        written = []

        a.setANC(true)
        XCTAssertEqual(written, [hexBytes(M4Capture.setANCOn)], "one in flight")
        a.handleLink(.data(hexBytes(M4Capture.setANCAck)))
        XCTAssertEqual(written.last, GaiaFrame(command: GaiaFrame.Command.getANC).bytes)
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getANC, "01")))

        written = []
        a.setTransparency(true)
        XCTAssertEqual(written, [GaiaFrame(command: GaiaFrame.Command.setNoiseMode, payload: hexBytes("01 02 02 01 03 01")).bytes],
                       "other two modes keep the state last read")
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.setNoiseMode, "")))
        XCTAssertEqual(written.last, GaiaFrame(command: GaiaFrame.Command.getNoiseModes).bytes)
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getNoiseModes, M4Capture.noiseModesTransparencyOn)))
        XCTAssertEqual(a.noiseModes?.transparency, true)

        written = []
        a.setEQ(band: 0, gain: -30)
        XCTAssertEqual(written, [hexBytes(M4Capture.setEQBand0)])
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.setEQBand, "")))
        XCTAssertEqual(written.last, SennheiserAdapter.getEQBand(0).bytes)
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getEQBand, "14")))
        XCTAssertEqual(a.eq.first, 20)
        XCTAssertNil(a.inFlight)

        written = []
        a.setEQ(band: 1, gain: 500)
        XCTAssertEqual(written, [SennheiserAdapter.setEQBand(1, gain: 60).bytes], "clamped to the reported range")
        a.setEQ(band: 7, gain: 0)
        XCTAssertTrue(host.logs.contains { $0.contains("EQ bandı 7 yok") })
    }

    /// TestFlight 30.11.2026: the switches never moved. The section held the adapter as a plain
    /// reference, so SwiftUI kept the first drawing whatever was read back.
    func testSectionRedrawsWithTheValueReadBack() throws {
        let a = makeAdapter(host: FakeHost())
        a.link.writeOverride = { _ in true }
        open(a)
        let view = NSHostingView(rootView: VStack { SennheiserAdapterSection(adapter: a) }.frame(width: 480, height: 900))
        view.frame = NSRect(x: 0, y: 0, width: 480, height: 900)
        func image() throws -> Data {
            RunLoop.main.run(until: Date().addingTimeInterval(0.4))
            view.layoutSubtreeIfNeeded()
            let rep = try XCTUnwrap(view.bitmapImageRepForCachingDisplay(in: view.bounds))
            view.cacheDisplay(in: view.bounds, to: rep)
            return try XCTUnwrap(rep.tiffRepresentation)
        }
        _ = try image()
        let before = try image()
        XCTAssertEqual(try image(), before, "drawing is stable while nothing changes")
        a.setANC(false)
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.setANC, "")))
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getANC, "00")))
        XCTAssertEqual(a.ancOn, false)
        XCTAssertNotEqual(try image(), before)
    }

    func testChangeTheHeadphonesDidNotTakeIsReported() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.link.writeOverride = { _ in true }
        open(a)

        // Acknowledged, but read back unchanged.
        a.setANC(false)
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.setANC, "")))
        XCTAssertFalse(a.changeNotApplied, "the read decides")
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getANC, "01")))
        XCTAssertTrue(a.changeNotApplied)
        XCTAssertTrue(host.logs.contains { $0.contains("kulaklık değişikliği uygulamadı") })

        // The next change clears it; taken, it stays clear.
        a.setANC(false)
        XCTAssertFalse(a.changeNotApplied)
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.setANC, "")))
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getANC, "00")))
        XCTAssertFalse(a.changeNotApplied)

        // Refused with an error: the read that follows must not hide it.
        a.setTransparency(true)
        a.handleLink(.data(GaiaFrame(command: GaiaFrame.Command.setNoiseMode | 0x0180, payload: [0x05]).bytes))
        XCTAssertTrue(a.changeNotApplied)
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getNoiseModes, M4Capture.noiseModesPayload)))
        XCTAssertTrue(a.changeNotApplied)
        XCTAssertEqual(a.noiseModes?.transparency, false)
    }

    /// The second change carried the first one's old value and switched it back off.
    func testASecondQuickChangeKeepsTheFirst() {
        let a = makeAdapter(host: FakeHost())
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        open(a)
        a.setTransparency(true)
        a.setAntiWind(.off)                     // before the first one was read back
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.setNoiseMode, "")))
        XCTAssertEqual(written.last, GaiaFrame(command: GaiaFrame.Command.setNoiseMode, payload: hexBytes("01 00 02 01 03 01")).bytes)

        XCTAssertNil(a.eqTarget(0))
        a.setEQ(band: 0, gain: 10)
        XCTAssertEqual(a.eqTarget(0), 10, "the next press starts from here")
        a.setEQ(band: 0, gain: -20)
        XCTAssertEqual(a.eqTarget(0), -20)
        XCTAssertNil(a.eqTarget(1))
    }

    /// A slider drag: the read of an older value says nothing about the newer one still waiting.
    func testOlderReadDoesNotJudgeANewerChange() {
        let a = makeAdapter(host: FakeHost())
        a.link.writeOverride = { _ in true }
        open(a)
        a.setEQ(band: 0, gain: 10)
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.setEQBand, "")))
        a.setEQ(band: 0, gain: 20)   // while the read of 10 is in flight
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getEQBand, "0A")))
        XCTAssertFalse(a.changeNotApplied)
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.setEQBand, "")))
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getEQBand, "14")))
        XCTAssertFalse(a.changeNotApplied)
        XCTAssertEqual(a.eq.first, 20)
    }

    func testWritesNeedTheModesAndAnOpenChannel() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.setANC(true)
        XCTAssertTrue(written.isEmpty)
        XCTAssertTrue(host.logs.contains { $0.contains("kanal hazır değil") })
        a.handleLink(.opened)
        written = []
        a.setAdaptive(false)
        XCTAssertTrue(written.isEmpty, "noise modes not read yet: no partial table")
        XCTAssertTrue(host.logs.contains { $0.contains("gürültü modları henüz okunmadı") })
    }

    func testUnansweredRequestTimesOut() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        XCTAssertEqual(written.count, 1)

        clock += SennheiserAdapter.timeout - 0.5
        a.refreshStatus()
        XCTAssertEqual(written.count, 1, "still waiting")
        XCTAssertEqual(a.inFlight?.command, GaiaFrame.Command.getModel)

        // Half a frame arrives late; after the timeout it must not shift the next reply.
        a.handleLink(.data(Array(M4Capture.reply(to: GaiaFrame.Command.getModel, M4Capture.modelPayload).prefix(5))))
        clock += 1
        a.refreshStatus()
        XCTAssertEqual(written[1], SennheiserAdapter.startRequests[1].bytes, "skipped to the next request")
        XCTAssertTrue(host.logs.contains { $0.contains("0x1206 yanıtsız kaldı") })
        assertDiagnosticCode(.sennheiser, "TIMEOUT")
        XCTAssertNil(a.model)
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getFirmware, M4Capture.firmwarePayload)))
        XCTAssertEqual(a.firmware, "3.38.3")
    }

    func testSilentLinkTimesOutWithoutARefresh() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        let timers = FakeTimers()
        timers.install(on: a)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        XCTAssertTrue(a.timerArmed)
        XCTAssertEqual(timers.delays.last, SennheiserAdapter.timeout)

        // Nothing comes back and no status refresh runs: the timer alone moves the queue on.
        clock += SennheiserAdapter.timeout
        timers.fireLast()
        XCTAssertEqual(written, [SennheiserAdapter.startRequests[0].bytes, SennheiserAdapter.startRequests[1].bytes])
        XCTAssertTrue(host.logs.contains { $0.contains("0x1206 yanıtsız kaldı") })
        XCTAssertEqual(timers.delays.last, SennheiserAdapter.timeout, "new timer for the next request")

        // A reply re-arms for the request after it; a close cancels and a stale timer does nothing.
        clock += 1
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getFirmware, M4Capture.firmwarePayload)))
        XCTAssertEqual(written.count, 3)
        let beforeClose = timers.count - 1
        a.handleLink(.closed(nil))
        XCTAssertFalse(a.timerArmed)
        XCTAssertGreaterThan(timers.cancelled, 0)
        clock += 10
        timers.fire(beforeClose)
        timers.fire(0)
        XCTAssertEqual(written.count, 3, "no write after the channel closed")
        XCTAssertEqual(a.inFlight, GaiaFrame(command: GaiaFrame.Command.getBattery), "nothing expired either")
    }

    /// A hold-back window only narrowed the race. An EQ band reply that comes 6.5 s after
    /// its request (later than any fixed window) must still not be stored as the next band's gain.
    func testLateEQBandReplyDoesNotLandOnTheNextBand() {
        typealias C = GaiaFrame.Command
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        let timers = FakeTimers()
        timers.install(on: a)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        for r in Self.capturedStartReplies.prefix(7) { a.handleLink(.data(r)) }
        XCTAssertEqual(a.inFlight, SennheiserAdapter.getEQBand(0))

        // Band 0 times out. Band 1 (same command, reply without band) may not go before a different
        // read has been answered: replies come in order, so that answer proves band 0's is not coming.
        clock += SennheiserAdapter.timeout
        timers.fireLast()
        XCTAssertEqual(a.staleCommands, [C.getEQBand])
        XCTAssertEqual(written.last, hexBytes(M4Capture.batteryRequest), "battery read as a barrier")
        XCTAssertEqual(a.queuedCommands.first, C.getEQBand, "band 1 waits behind it")

        // The barrier goes unanswered too; band 1 still waits, a second barrier goes.
        clock += SennheiserAdapter.timeout
        timers.fireLast()
        XCTAssertEqual(a.staleCommands, [C.getEQBand, C.getBattery])
        XCTAssertEqual(written.last, GaiaFrame(command: C.getFirmware).bytes)

        // Band 0's reply (0x1102) comes 6.5 s after its request: dropped, not stored as any band.
        clock += 0.5
        a.handleLink(.data(M4Capture.reply(to: C.getEQBand, "14")))
        XCTAssertEqual(a.eq, [nil, nil, nil, nil, nil])
        XCTAssertTrue(host.logs.contains { $0.contains("0x1002 geç yanıtı yok sayıldı") })
        XCTAssertEqual(a.inFlight?.command, C.getFirmware)
        // So does the late battery reply: it is not the firmware read's answer.
        a.handleLink(.data(hexBytes(M4Capture.batteryReply)))
        XCTAssertEqual(a.inFlight?.command, C.getFirmware)

        // The barrier's own answer clears the stale marks; band 1 goes and its reply is band 1's.
        a.handleLink(.data(M4Capture.reply(to: C.getFirmware, M4Capture.firmwarePayload)))
        XCTAssertEqual(a.staleCommands, [])
        XCTAssertEqual(written.last, SennheiserAdapter.getEQBand(1).bytes)
        a.handleLink(.data(M4Capture.reply(to: C.getEQBand, "0A")))
        XCTAssertEqual(a.eq, [nil, 10, nil, nil, nil])
        XCTAssertEqual(written.last, SennheiserAdapter.getEQBand(2).bytes, "the rest go without waiting")
        XCTAssertEqual(written.filter { $0 == SennheiserAdapter.getEQBand(1).bytes }.count, 1)
    }

    /// A different command next needs no barrier; a write's read-back follows it directly.
    func testTimeoutBeforeADifferentCommandNeedsNoBarrier() {
        typealias C = GaiaFrame.Command
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        let timers = FakeTimers()
        timers.install(on: a)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        open(a)
        written = []
        a.setEQ(band: 2, gain: 10)
        clock += SennheiserAdapter.timeout
        timers.fireLast()
        XCTAssertEqual(written, [SennheiserAdapter.setEQBand(2, gain: 10).bytes, SennheiserAdapter.getEQBand(2).bytes])
        // The late write acknowledgement is dropped; the read-back's reply is stored and clears the mark.
        a.handleLink(.data(M4Capture.reply(to: C.setEQBand, "")))
        XCTAssertNotNil(a.inFlight)
        a.handleLink(.data(M4Capture.reply(to: C.getEQBand, "0A")))
        XCTAssertEqual(a.eq[2], 10)
        XCTAssertEqual(a.staleCommands, [])
        XCTAssertNil(a.inFlight)
    }

    /// When every barrier read is stale the device is not answering: the queue is dropped instead of
    /// sending reads forever, and the status poll's battery read (a plain level, nothing that can land
    /// on the wrong band) is the only thing that still goes, once per refresh.
    func testSilentDeviceDropsTheQueueInsteadOfLooping() {
        typealias C = GaiaFrame.Command
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        let timers = FakeTimers()
        timers.install(on: a)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        for _ in SennheiserAdapter.startRequests {
            clock += SennheiserAdapter.timeout
            timers.fireLast()
        }
        XCTAssertEqual(written, SennheiserAdapter.startRequests.map(\.bytes), "each start read once, no barrier needed")
        XCTAssertNil(a.inFlight)
        XCTAssertFalse(a.timerArmed)

        a.refreshStatus()
        XCTAssertEqual(written.last, hexBytes(M4Capture.batteryRequest), "the poll still reads the battery")
        clock += SennheiserAdapter.timeout
        timers.fireLast()
        XCTAssertNil(a.inFlight)
        XCTAssertFalse(a.timerArmed, "nothing loops on a silent device")

        // A write goes (it is not stale), but its read-back has no barrier left: both are dropped.
        a.setANC(true)
        XCTAssertEqual(written.last, hexBytes(M4Capture.setANCOn))
        clock += SennheiserAdapter.timeout
        timers.fireLast()
        XCTAssertNil(a.inFlight)
        XCTAssertEqual(a.queuedCommands, [])
        XCTAssertFalse(a.timerArmed)
        XCTAssertEqual(written.count, SennheiserAdapter.startRequests.count + 2)
        XCTAssertTrue(host.logs.contains { $0.contains("yanıt vermiyor") })
        assertDiagnosticCode(.sennheiser, "TIMEOUT")

        // It answers again: the battery reply clears the marks and reads go as usual.
        a.refreshStatus()
        a.handleLink(.data(hexBytes(M4Capture.batteryReply)))
        XCTAssertEqual(a.battery, 90)
        XCTAssertEqual(a.staleCommands, [])
    }

    /// (c) end to end: the real main-queue timer, not the fake, moves a silent link on with no refresh.
    /// The clock jumps by each timer's delay so the test does not wait 3 s per request.
    func testRealTimerMovesASilentLinkOn() {
        let a = makeAdapter(host: FakeHost())
        var clock = Date(timeIntervalSince1970: 1_000)
        a.now = { clock }
        a.scheduleTimer = { delay, body in VendorLayerAdapter.mainQueueTimer(0.01) { clock += delay; body() } }
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        XCTAssertEqual(written.count, 1)
        let done = expectation(description: "every start read timed out")
        func poll() {
            if !a.timerArmed { return done.fulfill() }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.01, execute: poll)
        }
        poll()
        wait(for: [done], timeout: 5)
        XCTAssertEqual(written, SennheiserAdapter.startRequests.map(\.bytes))
        XCTAssertNil(a.inFlight)
        XCTAssertEqual(a.staleCommands.count, SennheiserAdapter.startRequests.count)
    }

    func testMainQueueTimerRunsAndCancels() {
        var ran: [String] = []
        let cancel = VendorLayerAdapter.mainQueueTimer(0.05) { ran.append("cancelled") }
        _ = VendorLayerAdapter.mainQueueTimer(0.05) { ran.append("kept") }
        cancel()
        let done = expectation(description: "timer")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { done.fulfill() }
        wait(for: [done], timeout: 2)
        XCTAssertEqual(ran, ["kept"])
    }

    func testEQReplyOutOfRangeIsDropped() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        for r in Self.capturedStartReplies.prefix(7) { a.handleLink(.data(r)) }
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getEQBand, "7F")))   // +12.7 dB, outside -6...+6
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getEQBand, "E2 00"))) // two bytes
        XCTAssertEqual(a.eq, [nil, nil, nil, nil, nil])
        XCTAssertEqual(a.inFlight, SennheiserAdapter.getEQBand(2))
    }

    func testRefreshPollsBatteryOnce() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.refreshStatus()
        XCTAssertTrue(written.isEmpty, "channel closed: nothing sent")
        open(a)
        written = []
        a.refreshStatus()
        a.refreshStatus()
        XCTAssertEqual(written, [hexBytes(M4Capture.batteryRequest)], "second refresh while one is in flight is dropped")
        a.handleLink(.data(M4Capture.reply(to: GaiaFrame.Command.getBattery, "4B")))
        XCTAssertEqual(a.battery, 75)
    }

    func testOtherVendorsFramesAreIgnored() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes("FF03 0000 000A 1306")))
        XCTAssertEqual(written.count, 1)
        XCTAssertNotNil(a.inFlight)
    }

    func testOutOfRangeValuesAreDropped() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        let bad = [M4Capture.reply(to: GaiaFrame.Command.getModel, "00"),
                   M4Capture.reply(to: GaiaFrame.Command.getFirmware, "00 03"),
                   M4Capture.reply(to: GaiaFrame.Command.getBattery, "C8"),
                   M4Capture.reply(to: GaiaFrame.Command.getANC, "07")]
        for r in bad { a.handleLink(.data(r)) }
        XCTAssertNil(a.model)
        XCTAssertNil(a.firmware)
        XCTAssertNil(a.battery)
        XCTAssertNil(a.ancOn)
        XCTAssertEqual(written.count, 5, "bad replies still advance the queue")
    }

    func testValuesAreWithdrawnWhenTheChannelCloses() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        for r in Self.capturedStartReplies { a.handleLink(.data(r)) }
        XCTAssertEqual(host.batteries.last, BatteryLevels(main: 90))
        a.handleLink(.closed(nil))
        XCTAssertEqual(host.batteries.last, BatteryLevels(), "macOS's number (none here) is shown again")
        XCTAssertNil(a.battery)
        XCTAssertNil(a.ancOn)
        XCTAssertNil(a.noiseModes)
        XCTAssertNil(a.bassBoost)
        XCTAssertTrue(a.eq.isEmpty)
        XCTAssertEqual(a.model, "M4AEBT PRIDE", "the model does not change with the connection")
    }

    func testReopenRestartsTheSequence() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.closed(nil))
        a.handleLink(.opened)
        XCTAssertEqual(written, [SennheiserAdapter.startRequests[0].bytes, SennheiserAdapter.startRequests[0].bytes])
    }
}

/// Which adapter a device gets, with the experimental switch off and on.
@MainActor
final class ExperimentalRoutingTests: XCTestCase {
    func identity(name: String = "Acme Buds", services: Set<String> = [KnownService.audioSink],
                  isAudio: Bool = true) -> DeviceIdentity {
        DeviceIdentity(name: name, address: "11:22:33:44:55:66", vendorID: nil, productID: nil,
                       serviceUUIDs: services, isAudio: isAudio)
    }

    let fastPair = FastPairAdapter.serviceUUID
    let sennheiser = SennheiserAdapter.serviceUUID

    func testSwitchIsOffByDefault() {
        let defaults = UserDefaults(suiteName: "sennheiser-\(UUID().uuidString)")!
        XCTAssertFalse(defaults.bool(forKey: ExperimentalAdapters.defaultsKey))
    }

    func testSwitchOffAlwaysGivesGeneric() {
        for services: Set<String> in [[KnownService.audioSink, fastPair], [KnownService.audioSink, sennheiser]] {
            let id = identity(services: services)
            XCTAssertEqual(AdapterRegistry.macLayerKind(for: id, experimental: false), .generic)
            let a = AdapterRegistry.makeMacLayerAdapter(device: FakeDevice(), identity: id, host: FakeHost(), experimental: false)
            XCTAssertTrue(a is GenericBluetoothAdapter)
        }
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity(name: "MOMENTUM 4"), experimental: false), .generic)
    }

    func testSwitchOnPicksTheMatchingAdapter() {
        let fp = identity(services: [KnownService.audioSink, fastPair])
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: fp, experimental: true), .fastPair)
        XCTAssertTrue(AdapterRegistry.makeMacLayerAdapter(device: FakeDevice(), identity: fp, host: FakeHost(),
                                                          experimental: true) is FastPairAdapter)

        let m4 = identity(services: [KnownService.audioSink, sennheiser])
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: m4, experimental: true), .sennheiser)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity(name: "Momentum 4 (Ana)"), experimental: true), .sennheiser)

        // A Momentum 4 that also offers Fast Pair goes to the Sennheiser adapter.
        let both = identity(name: "MOMENTUM 4", services: [KnownService.audioSink, fastPair, sennheiser])
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: both, experimental: true), .sennheiser)
    }

    func testSwitchOnWithoutMatchGivesGeneric() {
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity(), experimental: true), .generic)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity(services: [fastPair], isAudio: false), experimental: true), .generic)
        XCTAssertTrue(AdapterRegistry.makeMacLayerAdapter(device: FakeDevice(), identity: identity(), host: FakeHost(),
                                                          experimental: true) is GenericBluetoothAdapter)
    }

    func testSonyRoutingIsUnchanged() {
        let sony = identity(name: "WH-1000XM5", services: SonyControlService.identifiers.union([KnownService.audioSink, fastPair]))
        XCTAssertEqual(AdapterRegistry.kind(for: sony), .sony)
        XCTAssertEqual(AdapterRegistry.adapters.count, 2, "experimental adapters never enter the top-level registry")
        XCTAssertFalse(AdapterKind.sony.usesMacLayer)
        XCTAssertTrue(AdapterKind.fastPair.usesMacLayer)
        XCTAssertTrue(AdapterRegistry.probedServices.isSuperset(of: [fastPair, sennheiser]))
    }

    func testFastPairLeavesSonyToTheSonyDriver() {
        let key = AdapterRegistry.sonyEnabledKey
        let saved = UserDefaults.standard.object(forKey: key)
        defer { UserDefaults.standard.set(saved, forKey: key) }

        // Named like a Sony model, no Sony service UUID: the Sony driver matches by name.
        let sony = identity(name: "WH-1000XM5", services: [KnownService.audioSink, fastPair])
        UserDefaults.standard.set(true, forKey: key)
        XCTAssertEqual(FastPairAdapter.matchScore(sony), 0)
        XCTAssertNotEqual(AdapterRegistry.macLayerKind(for: sony, experimental: true), .fastPair)
        XCTAssertGreaterThan(FastPairAdapter.matchScore(identity(services: [KnownService.audioSink, fastPair])), 0)

        // With the Sony driver switched off the Fast Pair reads may take it.
        UserDefaults.standard.set(false, forKey: key)
        XCTAssertGreaterThan(FastPairAdapter.matchScore(sony), 0)
    }
}
