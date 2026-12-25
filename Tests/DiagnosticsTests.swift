// Test vectors — source and date. All written by hand on 26.11.2026 from the documented frame
// layouts; no capture from real hardware, no new third-party source. Names and addresses are made up
// ("Ayşe Yılmaz's Pixel Buds Pro", "Ayşe'nin WH-1000XM5", AA:BB:CC:DD:EE:99, 11:22:33:44:55:66,
// 11:22:33:A4:B5:C6).
//   Fast Pair  03 01 00 03 AA BB CC (Device Information · model ID), two frames in one read,
//              03 01 00 0A + name, 05 05 + name/address   docs/protocols/fastpair.md ← [MS] [DI], CC BY 4.0
//   JBL        AA · command · length · data (200/250-frame cap tests), 0x91      docs/protocols/jbl.md
//   Bose       block · function · flags(operator) · length: 01 05 03 00 → 01.05 op3   docs/protocols/bose.md
//   Nothing    protocolVersion 0xC001, continuation 01 02 is not a frame   docs/protocols/nothing-cmf.md
//   Huawei     ancState 0x2B2A                                               docs/protocols/huawei.md
//   Technics   earbudBattery 0x0CD6                    docs/protocols/technics.md ← [TAZ], MIT
//   Samsung    FD 0B 00 61 00 (message code 97)                              docs/protocols/samsung.md
//   Sennheiser GAIA getBattery 0x0603                docs/protocols/sennheiser.md ← S, D, MIT
//   Sony       XM5 handshake/events, PnP 0x054C/0x0DF0 (Doğrulandı)  the app's own XM5 driver and
//              docs/multibrand/sony-baseline.md
//   RFCOMM     0xe00002bc / 0xe00002c0 close/open status   IOKit IOReturn values (Apple public headers, A)
//   Filler     AB…, 01…, 02… runs and 00 padding only size or position the masking/cap tests; no meaning
// Error-code names (TIMEOUT, NAK, PROTOCOL_ERROR, PARSE, OPEN_FAILED, CHANNEL_CLOSED, …) are our own.
// `L()` returns the Turkish key in tests, so the layout asserts read Turkish; the English table is
// loaded from en.lproj in testEnglishReport….
import AppKit
import XCTest

/// Asserts that an adapter recorded a structured error code (TIMEOUT, PARSE, PROTOCOL_ERROR(…), …).
func assertDiagnosticCode(_ kind: AdapterKind, _ code: String, file: StaticString = #filePath, line: UInt = #line) {
    let failures = DiagnosticsLog.shared.snapshot.failures
    XCTAssertTrue(failures.contains { $0.kind == kind && $0.code == code },
                  "\(kind.rawValue) \(code) not recorded: \(failures.map { "\($0.kind.rawValue) \($0.code)" })",
                  file: file, line: line)
}

/// The diagnostics report: masking, the size cap and the layout testers paste into TestFlight.
@MainActor
final class DiagnosticsTests: XCTestCase {
    private let personalName = "Ayşe Yılmaz's Pixel Buds Pro"

    override func setUp() {
        super.setUp()
        DiagnosticsLog.shared.reset()
    }

    override func tearDown() {
        DiagnosticsLog.shared.reset()
        super.tearDown()
    }

    private func fastPairController() -> (HeadphoneController, FakeDevice, FastPairAdapter) {
        let device = FakeDevice()
        device.displayName = personalName
        device.isConnectedNow = true
        let hp = HeadphoneController()
        hp.buildChannel = .testFlight
        let identity = DeviceIdentity(name: personalName, address: device.address, vendorID: 0x00E0, productID: 0x1234,
                                      serviceUUIDs: [KnownService.audioSink, FastPairAdapter.serviceUUID], isAudio: true)
        let basic: (AdapterHost) -> GenericBluetoothAdapter = {
            GenericBluetoothAdapter(device: device, identity: identity, host: $0, routing: FakeRouting(),
                                    battery: FakeBattery(), schedule: { _, _ in }, now: { Date() })
        }
        let a = FastPairAdapter(device: device, identity: identity, host: hp, makeBasic: basic, openChannel: { _, _ in })
        a.link.writeOverride = { _ in true }
        hp.use(a)
        hp.state = .connected
        return (hp, device, a)
    }

    private func report(_ hp: HeadphoneController, log: DiagnosticsLog = .shared, byteLimit: Int = DiagnosticsReport.byteLimit) -> String {
        DiagnosticsReport.build(hp, log: log, appVersion: "1.6 (15)", macOS: "Version 14.6", macModel: "Mac15,3", hostAddress: "F0:18:98:01:02:03",
                                now: Date(timeIntervalSince1970: 0), byteLimit: byteLimit)
    }

    private func assertNoPersonalData(_ text: String, _ address: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(text.contains("Ayşe"), "name leaked:\n\(text)", file: file, line: line)
        XCTAssertFalse(text.contains("Yılmaz"), file: file, line: line)
        for separator in [":", "-", ""] {
            XCTAssertFalse(text.localizedCaseInsensitiveContains(address.replacingOccurrences(of: ":", with: separator)),
                           "address leaked:\n\(text)", file: file, line: line)
        }
    }

    // MARK: Masking

    func testAddressKeepsOnlyTheManufacturerHalf() {
        XCTAssertEqual(DiagnosticsPrivacy.maskAddress("ac:80:0a:12:34:56"), "AC:80:0A:XX:XX:XX")
        XCTAssertEqual(DiagnosticsPrivacy.maskAddress("AC-80-0A-12-34-56"), "AC:80:0A:XX:XX:XX")
        XCTAssertEqual(DiagnosticsPrivacy.maskAddress("garbage"), "XX:XX:XX:XX:XX:XX")
        XCTAssertEqual(DiagnosticsPrivacy.maskAddresses("to ac:80:0a:12:34:56 and 11-22-33-44-55-66."),
                       "to ac:80:0a:XX:XX:XX and 11-22-33-XX-XX-XX.")
        // Hex dumps are not addresses.
        XCTAssertEqual(DiagnosticsPrivacy.maskAddresses("3E 0C 00 00 00 00 08"), "3E 0C 00 00 00 00 08")
    }

    func testPersonNamesAreMaskedProductWordsStay() {
        XCTAssertEqual(DiagnosticsPrivacy.maskName(personalName), "••• •••'s Pixel Buds Pro")
        XCTAssertEqual(DiagnosticsPrivacy.maskName("Mehmet'in WH-1000XM5"), "•••'in WH-1000XM5")
        XCTAssertEqual(DiagnosticsPrivacy.maskName("Ayşe'nin Kulaklığı"), "•••'nin Kulaklığı")
        XCTAssertEqual(DiagnosticsPrivacy.maskName("WH-1000XM5"), "WH-1000XM5")
        XCTAssertEqual(DiagnosticsPrivacy.maskName("Bose QC Ultra Earbuds"), "Bose QC Ultra Earbuds")
        XCTAssertEqual(DiagnosticsPrivacy.maskName("Nothing Ear (2)"), "Nothing Ear (2)")
    }

    func testScrubFindsTheAddressInAnyByteOrderAndSeparator() {
        let address = "11:22:33:44:55:66"
        let text = "a 112233445566 b 66:55:44:33:22:11 c 665544332211 d 11 22 33 44 55 66 e \(personalName)"
        let out = DiagnosticsPrivacy.scrub(text, names: [personalName], addresses: [address])
        assertNoPersonalData(out, address)
        XCTAssertFalse(out.contains("665544332211"))
        XCTAssertTrue(out.contains("11:22:33:XX:XX:XX"))
        XCTAssertTrue(out.contains("••• •••'s Pixel Buds Pro"))
    }

    // MARK: Limits

    func testLogKeepsTheLastTwoHundredEvents() {
        let log = DiagnosticsLog()
        for i in 0..<250 { log.sent([0xAA, UInt8(i & 0xFF), 0x00], kind: .jbl) }
        let events = log.snapshot.events
        XCTAssertEqual(events.count, DiagnosticsLog.eventLimit)
        XCTAssertEqual(events.first?.command, "0x32")   // 50 is the oldest kept
        XCTAssertEqual(events.last?.command, "0xF9")
    }

    func testLongFramesAreShortenedInTheLog() {
        let log = DiagnosticsLog()
        log.received([UInt8](repeating: 0xAB, count: 40), kind: .bose)
        let e = log.snapshot.events[0]
        XCTAssertEqual(e.length, 40)
        XCTAssertFalse(e.outgoing)
        XCTAssertTrue(e.hex.hasSuffix(" …"))
        XCTAssertEqual(e.hex.split(separator: " ").count, DiagnosticsLog.hexBytes + 1)
    }

    func testReportStaysUnderTheByteLimitAndSaysWhatWasTrimmed() {
        let (hp, _, _) = fastPairController()
        var clock = Date(timeIntervalSince1970: 0)
        let log = DiagnosticsLog(now: { clock })
        for i in 0..<200 {
            clock += 1
            log.step("step \(i) " + String(repeating: "x", count: 250))
            log.sent([0xAA, UInt8(i), 0x20] + [UInt8](repeating: 0x01, count: 32), kind: .jbl)
        }
        log.error(.fastPair, code: "WRITE", detail: "write failed")
        let full = report(hp, log: log)
        XCTAssertLessThanOrEqual(full.utf8.count, DiagnosticsReport.byteLimit)

        let small = report(hp, log: log, byteLimit: 8 * 1024)
        XCTAssertLessThanOrEqual(small.utf8.count, 8 * 1024)
        XCTAssertTrue(small.contains("Kırpıldı: "))
        XCTAssertTrue(small.contains("fastPair WRITE write failed"), "errors are never trimmed")
        XCTAssertFalse(small.contains("step 199 "), "steps go before protocol frames")
        XCTAssertTrue(small.contains("TX jbl komut 0xC7 uzunluk 35"), "the newest frames stay")
        XCTAssertFalse(small.contains("step 0 "))
        XCTAssertFalse(small.contains("TX jbl komut 0x00 "))
    }

    // MARK: Format

    func testReportLayoutForAnExperimentalAdapter() {
        let (hp, device, fp) = fastPairController()
        DiagnosticsLog.shared.remember(name: personalName, address: device.address)
        fp.handleLink(.opened)
        fp.handleLink(.data(hexBytes("03010003AABBCC")))
        fp.handleLink(.closed("RFCOMM kapandı (0xe00002bc)"))
        hp.log("bağlanıyor: \(personalName) \(device.address)")

        let text = report(hp)
        let lines = text.components(separatedBy: "\n")
        XCTAssertEqual(lines.first, L("Bu rapor yalnız sen paylaşırsan gider"))
        XCTAssertTrue(lines[1].hasPrefix("Headphone Dial tanılama raporu · "))
        XCTAssertEqual(lines[2], "Uygulama 1.6 (15) · testFlight")
        XCTAssertEqual(lines[3], "macOS Version 14.6")
        XCTAssertEqual(lines[4], "Mac Mac15,3")
        XCTAssertEqual(lines[5], "Kulaklık ••• •••'s Pixel Buds Pro · 11:22:33:XX:XX:XX")
        XCTAssertTrue(text.contains("Fast Pair model kimliği AABBCC"))
        XCTAssertTrue(text.contains("PnP üretici 0x00E0 ürün 0x1234"))
        XCTAssertTrue(text.contains("Adaptör fastPair · \(L("Deneysel"))"))
        XCTAssertTrue(text.contains("Deneysel anahtarlar: "))
        XCTAssertTrue(text.contains("== Hatalar (1) =="))
        XCTAssertTrue(text.contains("fastPair CHANNEL_CLOSED(0xe00002bc)"))
        XCTAssertTrue(text.contains("== Bağlantı ve el sıkışma adımları ("))
        XCTAssertTrue(text.contains("== Protokol olayları: son "))
        XCTAssertTrue(text.contains("RX fastPair komut 03.01 uzunluk 7 03 01 00 03 AA BB CC"))
        XCTAssertTrue(text.contains(" TX fastPair komut "), "the opening request is logged:\n\(text)")
        assertNoPersonalData(text, device.address)
        XCTAssertTrue(DiagnosticsLog.shared.hasErrors(for: .fastPair))
    }

    func testNormalDisconnectIsNotAnError() {
        let (_, _, fp) = fastPairController()
        fp.handleLink(.closed(L("Kulaklık bağlantısı kesildi.")))
        fp.handleLink(.closed(nil))
        XCTAssertFalse(DiagnosticsLog.shared.hasErrors(for: .fastPair))
    }

    func testEmptySectionsShowADash() {
        let (hp, _, _) = fastPairController()
        let text = report(hp, log: DiagnosticsLog())
        XCTAssertTrue(text.contains("== Hatalar (0) ==\n-"))
        XCTAssertTrue(text.contains("== Protokol olayları: son 0 (en çok 200) ==\n-"))
    }

    func testSonyReportIsVerifiedAndRecordsFrames() {
        let session = SonySession()
        session.connect()
        XCTAssertTrue(report(session.controller).contains("Adaptör sony · \(L("Deneysel"))"), "a name match is not verified")

        // The verified headphones, recognised by their PnP ID (the name can be anything).
        session.clear()
        session.controller.disconnectSony()
        session.controller.prepareSony(identity: DeviceIdentity(name: "Ayşe'nin WH-1000XM5", address: "AA:BB:CC:DD:EE:99",
                                                                vendorID: 0x054C, productID: 0x0DF0, isAudio: true))
        session.controller.handle(.opened)
        session.acknowledge()
        session.device([0x01, 0x00, 0x03, 0x00, 0x20, 0x16, 0x00, 0x00])
        session.drain()
        let text = report(session.controller)
        XCTAssertTrue(text.contains("Adaptör sony · \(L("Doğrulandı"))"), text)
        XCTAssertTrue(text.contains("Kulaklık •••'nin WH-1000XM5 · AA:BB:CC:XX:XX:XX"))
        XCTAssertTrue(text.contains("PnP üretici 0x054C ürün 0x0DF0"))
        XCTAssertTrue(text.contains(" TX sony komut 0x0C/"))
        XCTAssertTrue(text.contains(" RX sony komut "))
        XCTAssertFalse(text.localizedCaseInsensitiveContains("AA:BB:CC:DD:EE:99"))
        XCTAssertFalse(AdapterKind.sony.isExperimental)
    }

    /// "Leave to Ayşe's iPhone" stays in the log after the headphones and their device list are gone.
    func testThePhonesNameIsMaskedAfterDisconnecting() {
        let session = SonySession()
        let hp = session.controller
        session.connect()
        hp.hostAddress = "AA:BB:CC:DD:EE:01"
        hp.pairedDevices = [PairedDevice(mac: "AA:BB:CC:DD:EE:01", name: "Mac", connected: true, playing: true),
                            PairedDevice(mac: "AA:BB:CC:DD:EE:02", name: "Zerrin iPhone", connected: true, playing: false)]
        hp.releaseToPhone()
        hp.disconnectSony()
        XCTAssertTrue(hp.pairedDevices.isEmpty)
        XCTAssertTrue(hp.logLines.contains { $0.contains("Zerrin iPhone") })
        let text = report(hp)
        XCTAssertFalse(text.contains("Zerrin"), text)
        XCTAssertTrue(text.contains("••• iPhone"))
        UniversalHandoffClock.shared.releasedAt = .distantPast
        UniversalHandoffClock.shared.releasedToPhone = false
    }

    /// The phone playing on Bose headphones is known from this one frame only.
    func testAPhonesAddressInABoseFrameIsMasked() {
        let hp = SonySession().controller
        DiagnosticsLog.shared.received(hexBytes("05 01 03 09 00 06 01 A1 B2 C3 D4 E5 F6"), kind: .bose)
        DiagnosticsLog.shared.received(hexBytes("02 02 03 01 50 05 01 03 09 00 06 01 11 22 33 44 55 66"), kind: .bose)
        let text = report(hp)
        XCTAssertFalse(text.contains("D4 E5 F6"), text)
        XCTAssertFalse(text.contains("44 55"), text)
        XCTAssertTrue(text.contains("05 01 03 09 00 06 01 A1 B2 C3 XX XX XX"), text)
        XCTAssertEqual(DiagnosticsPrivacy.sourceAddresses(in: []), [])
    }

    /// Names the user typed or chose say something about the person, not about the headphones.
    func testRulesAreLoggedWithoutNames() {
        XCTAssertFalse(RuleTrigger.appRunning(bundleID: "x", name: "Zerrin Notes").kind.contains("Zerrin"))
        XCTAssertEqual(RuleTrigger.call.kind, RuleTrigger.call.title)
    }

    func testTheNameOfHeadphonesThatNeverConnectedIsMasked() {
        let session = SonySession()
        session.controller.genericHeadsetAppeared(name: "Zerrin Buds", sameAsSelected: true) {}
        session.controller.sonyHeadsetAppeared(name: "Zerrin WH-1000XM5") {}
        session.controller.connectJobs.cancelAll()
        XCTAssertFalse(report(session.controller).contains("Zerrin"))
    }

    func testFileNameIsPlainText() {
        XCTAssertTrue(DiagnosticsReport.fileName.hasPrefix("HeadphoneDial-diagnostics-"))
        XCTAssertTrue(DiagnosticsReport.fileName.hasSuffix(".txt"))
    }

    // MARK: Command IDs

    func testCommandIDsFollowEachBrandsHeader() {
        func id(_ kind: AdapterKind, _ bytes: [UInt8]?) -> String { DiagnosticsLog.commandID(kind: kind, bytes: bytes ?? []) }
        XCTAssertEqual(id(.sennheiser, GaiaFrame(command: GaiaFrame.Command.getBattery).bytes), "0x0603")
        XCTAssertEqual(id(.huawei, HuaweiFrame(command: HuaweiFrame.Command.ancState).bytes), "0x2B2A")
        XCTAssertEqual(id(.technics, TechnicsRaceFrame.makeRequest(id: TechnicsRaceFrame.ID.earbudBattery)?.bytes), "0x0CD6")
        XCTAssertEqual(id(.jbl, JBLFrame(command: JBLFrame.Command.noiseControl).bytes), "0x91")
        XCTAssertEqual(id(.samsung, [0xFD, 0x0B, 0x00, 0x61, 0x00]), "0x61")
        XCTAssertEqual(id(.bose, [0x01, 0x05, 0x03, 0x00]), "01.05 op3")
        XCTAssertEqual(id(.generic, [0x01, 0x02]), "-")
    }

    func testOnlySonyAndTheMacOSLayerAreNotExperimental() {
        XCTAssertEqual(AdapterKind.all.filter { !$0.isExperimental }, [.sony, .generic])
    }

    // MARK: Iteration 3 regressions

    func testMaskNameEdgeCases() {
        XCTAssertEqual(DiagnosticsPrivacy.maskName("O’Connor"), "•••", "an apostrophe inside a name is not a possessive")
        XCTAssertEqual(DiagnosticsPrivacy.maskName("O'Connor's Buds2"), "•••'s Buds2")
        XCTAssertEqual(DiagnosticsPrivacy.maskName("Mehmet’in AirPods"), "•••’in AirPods")
        XCTAssertEqual(DiagnosticsPrivacy.maskName("Ayse1990 QC45"), "••• QC45", "digits do not make a name a model")
        for model in ["WH-1000XM5", "QC45", "Buds2", "LIVE770NC", "JBL LIVE 770NC", "Galaxy Buds2 Pro"] {
            XCTAssertEqual(DiagnosticsPrivacy.maskName(model), model)
        }
    }

    func testAddressIsMaskedBeforeTheHexIsCut() {
        let address = "11:22:33:A4:B5:C6"
        // Device half starts at byte 14: a cut-then-mask would show "A4 B5" of the address.
        let across = [UInt8](repeating: 0, count: 14) + [0xA4, 0xB5, 0xC6, 0x01]
        let hex = DiagnosticsPrivacy.maskedHex(across, length: across.count, names: [], addresses: [address])
        XCTAssertEqual(hex, Array(repeating: "00", count: 14).joined(separator: " ") + " XX XX …")
        let reversed = [UInt8](repeating: 0, count: 15) + [0xC6, 0xB5, 0xA4]
        XCTAssertEqual(DiagnosticsPrivacy.maskedHex(reversed, length: reversed.count, names: [], addresses: [address]),
                       Array(repeating: "00", count: 15).joined(separator: " ") + " XX …")
        // Kept bytes reach past the cut so a longer frame is still matched.
        let log = DiagnosticsLog()
        log.received(across + [UInt8](repeating: 0x02, count: 60), kind: .bose)
        XCTAssertEqual(log.snapshot.events[0].bytes.count, DiagnosticsLog.keptBytes)
    }

    func testNameBytesInsideAFrameAreMasked() {
        let frame: [UInt8] = [0x03, 0x01, 0x00, 0x0A] + Array("Yılmaz".utf8) + [0x00]
        let hex = DiagnosticsPrivacy.maskedHex(frame, length: frame.count, names: [personalName], addresses: [])
        XCTAssertEqual(hex, "03 01 00 0A " + Array(repeating: "XX", count: "Yılmaz".utf8.count).joined(separator: " ") + " 00")
        let upper = Array("AYŞE".utf8)
        XCTAssertFalse(DiagnosticsPrivacy.maskedHex(upper, length: upper.count, names: [personalName], addresses: [])
            .contains(where: \.isNumber))

        let (hp, device, fp) = fastPairController()
        DiagnosticsLog.shared.remember(name: personalName, address: device.address)
        fp.handleLink(.opened)
        let address = device.address.split(separator: ":").compactMap { UInt8($0, radix: 16) }
        DiagnosticsLog.shared.received([0x05, 0x05] + Array("Ayşe".utf8) + address, kind: .fastPair)
        let text = report(hp)
        XCTAssertTrue(text.contains("RX fastPair komut 05.05 uzunluk 13 05 05 XX XX XX XX XX 11 22 33 XX XX XX"), text)
        assertNoPersonalData(text, device.address)
    }

    func testEveryReceivedFrameIsItsOwnEvent() {
        let (_, _, fp) = fastPairController()
        fp.handleLink(.opened)
        fp.handleLink(.data(hexBytes("03010003AABBCC" + "03010003DDEEFF")))
        let rx = DiagnosticsLog.shared.snapshot.events.filter { !$0.outgoing }
        XCTAssertEqual(rx.map(\.length), [7, 7], "two frames in one read are two events")
        XCTAssertEqual(rx.map(\.command), ["03.01", "03.01"])
    }

    func testChannelThatNeverOpenedIsAnOpenFailure() {
        let (_, _, fp) = fastPairController()
        fp.handleLink(.closed("RFCOMM açılamadı (0xe00002c0)"))
        assertDiagnosticCode(.fastPair, "OPEN_FAILED(0xe00002c0)")
        XCTAssertTrue(DiagnosticsLog.shared.hasExperimentalErrors)
    }

    func testMenuShortcutStateSurvivesADisconnect() {
        XCTAssertFalse(DiagnosticsLog.shared.hasExperimentalErrors)
        DiagnosticsLog.shared.error(.sony, code: "LINK", detail: "x")
        XCTAssertFalse(DiagnosticsLog.shared.hasExperimentalErrors, "the verified adapter does not raise the experimental shortcut")
        let (hp, _, fp) = fastPairController()
        fp.handleLink(.opened)
        fp.handleLink(.closed("RFCOMM kapandı (0xe00002bc)"))
        hp.state = .disconnected("x")
        XCTAssertTrue(DiagnosticsLog.shared.hasExperimentalErrors, "still true after the connection is gone")
    }

    func testStepsAreTrimmedBeforeProtocolEvents() {
        let (hp, _, _) = fastPairController()
        var clock = Date(timeIntervalSince1970: 0)
        let log = DiagnosticsLog(now: { clock })
        for i in 0..<200 {
            clock += 1
            log.step("step \(i) " + String(repeating: "x", count: 250))
            log.sent([0xAA, UInt8(i), 0x20] + [UInt8](repeating: 0x01, count: 32), kind: .jbl)
        }
        let text = report(hp, log: log, byteLimit: 40 * 1024)
        XCTAssertLessThanOrEqual(text.utf8.count, 40 * 1024)
        let lines = text.components(separatedBy: "\n")
        XCTAssertEqual(lines.filter { $0.contains(" TX jbl komut ") }.count, 200, "all 200 frames stay")
        let steps = lines.filter { $0.contains(" step ") }.count
        XCTAssertGreaterThan(steps, 0)
        XCTAssertLessThan(steps, 200)
        XCTAssertTrue(text.contains("== Protokol olayları: son 200 (en çok 200) =="))
    }

    func testByteLimitHoldsForAHugeHeaderOrErrorList() {
        let (hp, _, _) = fastPairController()
        let log = DiagnosticsLog()
        for i in 0..<DiagnosticsLog.errorLimit { log.error(.bose, code: "PARSE", detail: "\(i) " + String(repeating: "ş", count: 140)) }
        for limit in [600, 2 * 1024, 8 * 1024] {
            let text = report(hp, log: log, byteLimit: limit)
            XCTAssertLessThanOrEqual(text.utf8.count, limit, "limit \(limit)")
        }
        let header = String(repeating: "ğ", count: 50_000)   // 100 000 bytes
        let cut = DiagnosticsReport.capped(header, byteLimit: DiagnosticsReport.byteLimit, localize: { $0 })
        XCTAssertLessThanOrEqual(cut.utf8.count, DiagnosticsReport.byteLimit)
        XCTAssertTrue(cut.hasSuffix("\nRapor 64 KB sınırında kesildi"))
        XCTAssertTrue(cut.hasPrefix("ğğ"), "cut on a character boundary")
        XCTAssertEqual(DiagnosticsReport.capped("kısa", byteLimit: 100, localize: { $0 }), "kısa")
    }

    func testEnglishReportHasNoTurkishLeft() throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Resources/en.lproj/Localizable.strings")
        let table = try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String])
        let keys = ["Bu rapor yalnız sen paylaşırsan gider", "Headphone Dial tanılama raporu · %@", "Uygulama %@ · %@",
                    "Kulaklık %@ · %@", "Model %@ · model kimliği %@ · tanıma: %@ · ürün yazılımı %@",
                    "Fast Pair model kimliği %@", "PnP üretici 0x%04X ürün %@", "Adaptör %@ · %@ · denetim %@ · durum %@",
                    "Deneysel anahtarlar: %@", "komut %@ uzunluk %d", "Kırpıldı: %d KB sınırı için en eski %d satır çıkarıldı",
                    "Hatalar (%d)", "Bağlantı ve el sıkışma adımları (%d)", "Protokol olayları: son %d (en çok %d)",
                    "Rapor %d KB sınırında kesildi", "bağlı", "bağlanıyor", "aranıyor", "bağlı değil", "bilinmeyen marka",
                    "(şunlardan biri: %@)", "(model bilinmiyor)", "model adı", "seri adı", "ürün kimliği",
                    "Fast Pair model kimliği", "servis UUID'si", "marka adı", "üretici kimliği", "LE cihaz bilgisi",
                    "Deneysel", "Doğrulandı", "açık", "kapalı", "Tanılama", "Raporu kopyala", "Dosyaya kaydet (.txt)",
                    "Rapor kaydedildi.", "Rapor panoya kopyalandı. TestFlight geri bildirimine yapıştırabilirsin.",
                    "Deneysel adaptör hata verdi; tanılama raporu sorunu bulmamıza yardım eder.",
                    "Bağlantı adımlarını, son protokol olaylarını ve hata kodlarını içerir. Kulaklık adı ve adresi maskelenir; hiçbir şey internete gönderilmez."]
        for key in keys { XCTAssertNotNil(table[key], "missing English: \(key)") }

        let (hp, _, fp) = fastPairController()
        fp.handleLink(.opened)
        fp.handleLink(.data(hexBytes("03010003AABBCC")))
        let log = DiagnosticsLog()
        log.step("connect")
        log.received(hexBytes("03010003AABBCC"), kind: .fastPair)
        log.error(.fastPair, code: "TIMEOUT", detail: "no reply")
        // A header-sized limit: the hard cap's marker is translated too.
        let english = DiagnosticsReport.build(hp, log: log, appVersion: "1.6 (15)", macOS: "Version 14.6", macModel: "Mac15,3",
                                              hostAddress: "F0:18:98:01:02:03", now: Date(timeIntervalSince1970: 0),
                                              byteLimit: 600, localize: { table[$0] ?? $0 })
        XCTAssertLessThanOrEqual(english.utf8.count, 600)
        XCTAssertTrue(english.contains("Headphone Dial diagnostics report · "))
        XCTAssertTrue(english.contains("Headphones ••• •••'s Pixel Buds Pro · 11:22:33:XX:XX:XX"))
        XCTAssertTrue(english.contains("Adapter fastPair · Experimental"), english)
        XCTAssertTrue(english.hasSuffix("\nReport cut at the 1 KB limit"), english)
        XCTAssertNil(english.rangeOfCharacter(from: CharacterSet(charactersIn: "çğıİöşüÇĞÖŞÜ")), "Turkish left:\n\(english)")
        let full = DiagnosticsReport.build(hp, log: log, appVersion: "1.6 (15)", macOS: "Version 14.6", macModel: "Mac15,3",
                                           hostAddress: "F0:18:98:01:02:03", now: Date(timeIntervalSince1970: 0),
                                           localize: { table[$0] ?? $0 })
        XCTAssertTrue(full.contains("== Protocol events, last 1 of max 200 =="))
        XCTAssertTrue(full.contains("RX fastPair cmd 03.01 len 7 03 01 00 03 AA BB CC"))
        XCTAssertTrue(full.contains("== Connection and handshake steps (1) =="))
        XCTAssertTrue(full.contains("== Errors (1) ==") && full.contains("fastPair TIMEOUT no reply"), full)
        XCTAssertNil(full.rangeOfCharacter(from: CharacterSet(charactersIn: "çğıİöşüÇĞÖŞÜ")), "Turkish left:\n\(full)")
    }

    func testClipboardAndFileGetTheSameMaskedReport() throws {
        let (hp, device, fp) = fastPairController()
        DiagnosticsLog.shared.remember(name: personalName, address: device.address)
        fp.handleLink(.opened)
        fp.handleLink(.closed("RFCOMM kapandı (0xe00002bc)"))
        hp.log("bağlanıyor: \(personalName) \(device.address)")
        let saved = DiagnosticsReport.exportBuilder
        defer { DiagnosticsReport.exportBuilder = saved }
        var builds = 0
        DiagnosticsReport.exportBuilder = { hp in builds += 1; return self.report(hp) }

        let pasteboard = NSPasteboard(name: .init("t385-diagnostics-test"))
        defer { pasteboard.releaseGlobally() }
        DiagnosticsReport.copy(hp, pasteboard: pasteboard)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("t385-\(UUID().uuidString).txt")
        defer { try? FileManager.default.removeItem(at: url) }
        XCTAssertTrue(DiagnosticsReport.write(hp, to: url))

        let copied = try XCTUnwrap(pasteboard.string(forType: .string))
        let file = try String(contentsOf: url, encoding: .utf8)
        XCTAssertEqual(builds, 2, "both paths go through the one builder")
        XCTAssertEqual(copied, file)
        XCTAssertEqual(copied, report(hp))
        assertNoPersonalData(copied, device.address)
        XCTAssertTrue(copied.contains("fastPair CHANNEL_CLOSED(0xe00002bc)"))
    }
}
