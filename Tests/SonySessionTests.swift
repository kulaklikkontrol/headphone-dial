import XCTest

/// The functional spec and the three redacted WH-1000XM5 2.5.1 device sessions (2026-11-11).
@MainActor
final class SonySessionTests: XCTestCase {
    private let currentStart: [UInt8] = [0x01, 0, 3, 0, 0x20, 0x16, 0, 0]

    func testOnlySuccessfulCurrentRFCOMMOpenStartsHandshake() {
        let session = SonySession()
        let controller = session.controller
        let link = controller.link
        link.onEvent = { [weak controller] in controller?.handle($0) }
        let identity = DeviceIdentity(name: "WH-1000XM5", address: "AA:BB:CC:DD:EE:99", isAudio: true)
        controller.prepareSony(identity: identity)
        let failed = link.beginSession()
        link.channelOpened(session: failed, success: false, status: -1)
        guard case .disconnected = controller.state else {
            return XCTFail("A failed open should end the current attempt")
        }
        XCTAssertTrue(session.written.isEmpty)

        controller.prepareSony(identity: identity)
        let current = link.beginSession()
        link.channelOpened(session: failed, success: true)
        XCTAssertTrue(session.written.isEmpty)
        link.channelOpened(session: current, success: true)
        XCTAssertEqual(session.payloads, [[0, 0]])
        XCTAssertEqual(session.commands.first?.sequence, 0)
        XCTAssertEqual(controller.state, .connecting)
    }

    func testXM5FirstReadWaveFollowsRecordedOrder() {
        let session = SonySession()
        session.connect()
        let primary: [[UInt8]] = [
            [4, 2], [0x22, 0], [0x12, 2], [0x66, 0x17], [0x66, 0x19], [0x50, 0, 0], [0x50, 4, 0],
            [0x56, 0], [0xf6, 0x0c], [0xfa, 0x0c], [0xe6, 1], [0xe6, 2], [0xd6, 0xd2], [0xfa, 3],
            [0xf6, 0x0d], [0xf6, 4], [0xf6, 1], [0x26, 5], [0xd6, 0xd1]
        ]
        let secondary: [[UInt8]] = [[0x46, 1], [0x30, 2], [0x32, 2], [0x36, 2], [0x36, 1]]
        let reads = Array(session.commands.dropFirst())
        XCTAssertEqual(reads.filter { $0.kind == .primary }.map(\.payload), primary)
        XCTAssertEqual(reads.filter { $0.kind == .secondary }.map(\.payload), secondary)
        XCTAssertEqual(reads.suffix(5).map(\.kind), Array(repeating: .secondary, count: 5))
    }

    func testLegacyHandshakeNegotiatesLegacyReads() {
        let session = SonySession()
        session.begin(name: "WH-1000XM4")
        session.acknowledge()
        session.device([1, 0, 0, 0])
        session.drain()
        XCTAssertEqual(session.controller.state, .connected)
        XCTAssertTrue(session.payloads.contains([0x10, 0]))
        XCTAssertTrue(session.payloads.contains([0x56, 1]))
        XCTAssertTrue(session.payloads.contains([0x36, 0]))
        XCTAssertFalse(session.controller.isHardwareTested)
        XCTAssertNotEqual(session.controller.capabilities, .full)
    }

    func testEveryIncomingControlFrameGetsOppositeBitAcknowledgement() {
        let session = SonySession()
        session.connect()
        session.clear()
        session.device([0x23, 0, 0x64, 0], sequence: 0)
        session.device([0x37, 1, 0], kind: .secondary, sequence: 1)
        XCTAssertEqual(session.written, [
            [0x3e, 1, 1, 0, 0, 0, 0, 2, 0x3c],
            [0x3e, 1, 0, 0, 0, 0, 0, 1, 0x3c]
        ])
    }

    func testEmptyControlIsAcknowledgedWithoutAStateChange() {
        let session = SonySession()
        session.begin()
        session.clear()
        session.device([])
        XCTAssertEqual(session.written, [[0x3e, 1, 1, 0, 0, 0, 0, 2, 0x3c]])
        XCTAssertEqual(session.controller.state, .connecting)
    }

    func testSecondWriteWaitsForAcknowledgementAndUsesReportedSequence() {
        let session = SonySession()
        session.connect()
        session.clear()
        session.controller.setDsee(true)
        session.controller.setTouchPanel(false)
        XCTAssertEqual(session.payloads, [[0xe8, 1, 1]])
        session.acknowledge(sequence: 1)
        XCTAssertEqual(session.payloads, [[0xe8, 1, 1], [0xd8, 0xd2, 0, 1]])
        XCTAssertEqual(session.commands.last?.sequence, 1)
    }

    func testLatestSliderWriteReplacesPendingWriteInPlace() {
        let session = SonySession()
        session.connect()
        session.clear()
        let controller = session.controller
        controller.setDsee(true)
        controller.setNoiseMode(.ambient)
        controller.setTouchPanel(false)
        controller.ambientLevel = 8
        controller.sendAmbient()
        session.drain(acknowledgingFrom: 0)
        XCTAssertEqual(session.payloads, [
            [0xe8, 1, 1], [0x68, 0x17, 1, 1, 1, 0, 8], [0xd8, 0xd2, 0, 1]
        ])
    }

    func testTimeoutChecksWithAReadBeforeTheNextCommandAndNeverRepeatsASetting() {
        let session = SonySession()
        let clock = ManualScheduler()
        session.controller.sonyLane.startTimer = { delay, body in
            clock.schedule(delay, body)
            return {}
        }
        session.connect()
        session.clear()
        session.controller.setDsee(true)
        session.controller.setTouchPanel(false)
        clock.advance(1.4)
        XCTAssertEqual(session.payloads, [[0xe8, 1, 1]])
        clock.advance(0.1)
        XCTAssertEqual(session.payloads, [[0xe8, 1, 1], [4, 2]])
        XCTAssertEqual(Set(session.commands.map(\.sequence)).count, 1)
        XCTAssertTrue(session.controller.logLines.contains { $0.contains("onay zaman aşımı") })
        session.drain(acknowledgingFrom: 1)
        XCTAssertEqual(session.payloads, [[0xe8, 1, 1], [4, 2], [0xd8, 0xd2, 0, 1]])
    }

    func testSilentRFCOMMEndsSessionAfterConsecutiveMisses() {
        let session = SonySession()
        let clock = ManualScheduler()
        session.controller.sonyLane.startTimer = { delay, body in
            clock.schedule(delay, body)
            return {}
        }
        session.connect()
        session.clear()
        session.controller.requestAll()
        clock.advance(1.5)
        clock.advance(1.5)
        XCTAssertEqual(session.controller.state, .connected)
        clock.advance(1.5)
        XCTAssertEqual(session.controller.state, .disconnected("Kulaklık kontrol kanalı yanıt vermedi."))
        XCTAssertEqual(session.payloads.count, 3)
    }

    func testFailedWriteEndsHalfOpenSessionImmediately() {
        let session = SonySession()
        session.connect()
        session.acceptsWrites = false
        session.controller.refreshSonyBattery()
        XCTAssertEqual(session.controller.state, .disconnected("Kulaklık kontrol kanalı yanıt vermedi."))
        XCTAssertNil(session.controller.battery)
    }

    func testSettingsDoNotSendBeforeHandshakeOrWhileInDemo() {
        let session = SonySession()
        session.begin()
        session.clear()
        session.controller.setNoiseMode(.ambient)
        session.controller.setSpeakToChat(true)
        XCTAssertTrue(session.written.isEmpty)
        XCTAssertNil(session.controller.noiseMode)
        session.controller.startDemo()
        session.controller.setNoiseMode(.ambient)
        XCTAssertTrue(session.written.isEmpty)
        XCTAssertEqual(session.controller.noiseMode, .ambient)
    }

    func testChannelCloseDropsPartialFrameAndPendingWrites() {
        let session = SonySession()
        let controller = session.controller
        session.connect()
        controller.setDsee(true)
        controller.setTouchPanel(false)
        let wire = SonyFrame(kind: .primary, sequence: 0, payload: [0x23, 0, 0x64, 0]).encoded()!
        controller.handle(.data(Array(wire.prefix(5))))
        controller.handle(.closed(nil))
        XCTAssertNil(controller.battery)
        session.clear()
        session.begin()
        controller.handle(.data(Array(wire.dropFirst(5))))
        XCTAssertEqual(session.payloads, [[0, 0]])
        XCTAssertEqual(session.commands.first?.sequence, 0)
        XCTAssertNil(controller.battery)
    }

    func testRecordedFirstConnectionRestoresSettings() throws {
        try replayCapture(0, expectedCodec: .aac)
    }

    func testRecordedReconnectRestoresSettings() throws {
        try replayCapture(1, expectedCodec: .aac)
    }

    func testRecordedLaterConnectionReportsLDAC() throws {
        try replayCapture(2, expectedCodec: .ldac)
    }

    func testExperimentalModelAdvertisesOnlyFeaturesItReports() {
        let session = SonySession()
        session.begin(name: "WH-1000XM6")
        session.acknowledge()
        session.device(currentStart)
        session.drain()
        XCTAssertFalse(session.controller.isHardwareTested)
        XCTAssertFalse(session.controller.has(.noiseControl))
        session.device([0x67, 0x19, 1, 1, 1, 0, 16, 1, 7])
        XCTAssertTrue(session.controller.has([.noiseControl, .ambientLevel]))
        XCTAssertEqual(session.controller.autoAmbient, true)
        XCTAssertFalse(session.controller.has(.equalizer))
        XCTAssertNotEqual(session.controller.capabilities, .full)
    }

    /// Feedback 20.11.2026 (WH-1000XM3, firmware 4.5.2): everything works except the Devices tab. The
    /// older protocol answers the capacity and pairing reads but has no device list to show.
    func testOlderModelWithoutADeviceListHidesTheDevicesTab() {
        let session = SonySession()
        session.begin(name: "WH-1000XM3")
        session.acknowledge()
        session.device([0x01, 0x00, 0x40, 0x10])
        session.drain()
        XCTAssertEqual(session.controller.state, .connected)
        XCTAssertEqual(session.controller.sonyProtocol, .v1)
        session.device([0x31, 0x00, 0x01, 0x01], kind: .secondary, sequence: 1)
        session.device([0x33, 0x00, 0x01, 0x01], kind: .secondary)
        session.device([0x37, 0x00, 0x00, 0x00], kind: .secondary, sequence: 1)
        XCTAssertEqual(session.controller.maxConnectedDevices, 1)
        XCTAssertFalse(MainTab.visible(for: session.controller.capabilities).contains(.devices))

        // A real list still brings the tab.
        let list: [UInt8] = [0x37, 0x00, 0x01] + Array("AA:BB:CC:DD:EE:01".utf8) + [0x01, 0x03] + Array("Mac".utf8)
        session.device(list, kind: .secondary)
        XCTAssertEqual(session.controller.pairedDevices.count, 1)
        XCTAssertTrue(MainTab.visible(for: session.controller.capabilities).contains(.devices))
    }

    func testCurrentModelShowsTheDevicesTabFromTheCapacityReply() {
        let session = SonySession()
        session.connect()
        session.device([0x31, 0x02, 0x08, 0x02, 0x01], kind: .secondary, sequence: 1)
        XCTAssertTrue(MainTab.visible(for: session.controller.capabilities).contains(.devices))
    }

    func testNewCatalogEarbudsReadLeftRightBatteriesAndShowNoUnreportedControl() {
        let session = SonySession()
        session.begin(name: "WF-C700N")
        session.acknowledge()
        session.device(currentStart)
        session.drain()
        XCTAssertEqual(session.controller.state, .connected)
        XCTAssertTrue(session.payloads.contains([0x22, 0x09]))
        XCTAssertTrue(session.payloads.contains([0x22, 0x0a]))
        XCTAssertFalse(session.controller.isHardwareTested)
        XCTAssertTrue(session.controller.capabilities.isDisjoint(with: [.noiseControl, .equalizer, .speakToChat, .multipoint]))
    }

    @discardableResult
    private func replayCapture(_ index: Int, expectedCodec: PlaybackCodec, name: String = "WH-1000XM5") throws -> SonySession {
        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let fixture = repo.appendingPathComponent("docs/licensing/evidence/xm5-capture-2026-11-11.txt")
        let lines = try String(contentsOf: fixture, encoding: .utf8).split(separator: "\n")
        let begins = lines.indices.filter { lines[$0].hasSuffix("→ C1 00 00") }
        let start = try XCTUnwrap(begins.dropFirst(index).first)
        let end = try XCTUnwrap(lines.indices.dropFirst(start).first { lines[$0].hasSuffix("← C2 37 01 01") })
        let session = SonySession()
        session.begin(name: name)
        session.acknowledge()
        for line in lines[start...end] {
            let fields = line.split(separator: " ")
            guard fields.count >= 4, fields[1] == "←" else { continue }
            let raw = Array(fields.dropFirst(3))
            let payload = try captureBytes(raw)
            session.device(payload, kind: fields[2] == "C2" ? .secondary : .primary)
            session.drain()
        }
        let controller = session.controller
        XCTAssertEqual(controller.state, .connected)
        XCTAssertEqual(controller.firmware, "2.5.1")
        XCTAssertEqual(controller.battery, 100)
        XCTAssertEqual(controller.codec, expectedCodec)
        XCTAssertEqual(controller.noiseMode, .noiseCancelling)
        XCTAssertEqual(controller.ambientLevel, 20)
        XCTAssertEqual(controller.eqPreset?.number, 0x15)
        XCTAssertEqual(controller.eqBands, [0, 0, 2, 6, 10])
        XCTAssertEqual(controller.voiceAssistant, .mobile)
        XCTAssertEqual(controller.autoPowerOff, .whenTakenOff)
        XCTAssertEqual(controller.maxConnectedDevices, 2)
        XCTAssertEqual(controller.pairedDevices.count, 8)
        XCTAssertEqual(controller.pairedDevices.filter(\.playing).count, 1)
        return session
    }

    private func captureBytes(_ fields: [Substring]) throws -> [UInt8] {
        var bytes: [UInt8] = []
        var position = 0
        var address = 0
        while position < fields.count {
            let token = fields[position]
            if token == "MM" {
                XCTAssertEqual(Array(fields[position...].prefix(17)), Array(repeating: "MM", count: 17))
                bytes += Array(String(format: "AA:BB:CC:DD:EE:%02X", address).utf8)
                address += 1
                position += 17
            } else {
                let byte = token == "NN" ? UInt8(ascii: "x") : try XCTUnwrap(UInt8(token, radix: 16))
                bytes.append(byte)
                position += 1
            }
        }
        return bytes
    }

    // MARK: 1.4 shortcuts against the recorded XM5 sessions

    /// The ANC writes the menu sent on 22.11 on a real WH-1000XM5 (docs/multibrand/xm5-1.3-test/debug.log).
    private func hardwareVerifiedModeFrames() throws -> [(mode: ListeningMode, frame: SonyFrame)] {
        let repo = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let log = try String(contentsOf: repo.appendingPathComponent("docs/multibrand/xm5-1.3-test/debug.log"),
                             encoding: .utf8).split(separator: "\n").map(String.init)
        var frames: [(ListeningMode, SonyFrame)] = []
        for (index, line) in log.enumerated() {
            guard let range = line.range(of: "Command: setMode(\""),
                  let mode = ListeningMode(rawValue: String(line[range.upperBound...].prefix { $0 != "\"" })) else { continue }
            let tx = try XCTUnwrap(log[(index + 1)...].first { $0.contains("Sony TX") })
            let hex = tx.components(separatedBy: "Sony TX ")[1].split(separator: " ")
            var parser = SonyFrameParser()
            let frame = try XCTUnwrap(parser.consume(hex.compactMap { UInt8($0, radix: 16) }).first).get()
            XCTAssertEqual(frame.payload.first, 0x68)
            frames.append((mode, frame))
        }
        return frames
    }

    func testCycleShortcutSendsTheSameBytesAsTheHardwareVerifiedMenuCommands() throws {
        let verified = try hardwareVerifiedModeFrames()
        XCTAssertEqual(verified.map(\.mode), [.noiseCancelling, .ambient, .off, .noiseCancelling])
        let session = try replayCapture(0, expectedCodec: .aac)
        let hp = session.controller
        let savedCycle = hp.hotkeyCycle
        defer { hp.hotkeyCycle = savedCycle }
        hp.hotkeyCycle = .all
        hp.buildChannel = .testFlight
        hp.ambientLevel = 10                                    // the level on 22.11 (amb=10)
        hp.focusOnVoice = false
        for expected in verified.dropFirst() {
            let sent = session.sent { hp.performHotKey(.cycleMode) }
            XCTAssertEqual(hp.noiseMode, expected.mode)
            XCTAssertEqual(session.commands.map(\.kind), [expected.frame.kind])
            XCTAssertEqual(sent, [expected.frame.payload], "\(expected.mode)")
        }
    }

    // MARK: Hardware self-test

    /// Answers like the WH-1000XM5 did on 11.11: echoes DSEE and ANC writes when asked.
    private final class FakeXM5 {
        let session: SonySession
        var dsee: UInt8 = 0
        var anc: [UInt8] = [0x01, 0x00, 0x00, 0x14]
        var answersDsee = true
        var appliesDsee = true
        private var seen = 0

        init(_ session: SonySession) { self.session = session }

        @MainActor func respond(_: TimeInterval) async {
            session.drain()
            let commands = session.payloads
            for payload in commands[seen...] {
                switch Array(payload.prefix(2)) {
                case [0xe8, 0x01] where appliesDsee: dsee = payload[2]
                case [0x68, 0x17]: anc = Array(payload[2...])
                case [0xe6, 0x01] where answersDsee: session.device([0xe7, 0x01, dsee])
                case [0x66, 0x17]: session.device([0x67, 0x17] + anc)
                default: break
                }
            }
            seen = commands.count
            session.drain()
        }
    }

    private func selfTestSession(name: String = "WH-1000XM5", dsee: Bool = false) throws -> (SonySession, FakeXM5) {
        let session = try replayCapture(0, expectedCodec: .aac, name: name)
        session.controller.buildChannel = .testFlight
        session.controller.dsee = dsee
        session.drain()
        let fake = FakeXM5(session)
        fake.dsee = dsee ? 1 : 0
        return (session, fake)
    }

    private func runSelfTest(_ hp: HeadphoneController, _ fake: FakeXM5,
                             switches: [AutoSwitchRecord] = []) async -> HardwareSelfTest.Report {
        await HardwareSelfTest(hp, timeout: 0.5, pollInterval: 0.05, pause: fake.respond,
                               switches: { switches }, appVersion: "1.4 (11)").run()
    }

    func testSelfTestTogglesDseeAndStepsThroughTheCycleOnAWorkingXM5() async throws {
        let (session, fake) = try selfTestSession(name: "Alex's WH-1000XM5")
        let hp = session.controller
        let savedCycle = hp.hotkeyCycle
        defer { hp.hotkeyCycle = savedCycle }
        hp.hotkeyCycle = .all
        let report = await runSelfTest(hp, fake)
        XCTAssertEqual(report.steps.map(\.name), ["DSEE Extreme on", "DSEE Extreme off", "Shortcut → ambient",
                                                  "Shortcut → off", "Shortcut → noiseCancelling"])
        XCTAssertEqual(report.steps.map(\.outcome), Array(repeating: .ok, count: 5))
        XCTAssertEqual(report.steps.map { $0.sent?.prefix(2).map { $0 } },
                       [[0xe8, 0x01], [0xe8, 0x01], [0x68, 0x17], [0x68, 0x17], [0x68, 0x17]])
        XCTAssertEqual(report.passed, 5)
        XCTAssertEqual(hp.dsee, false)                          // back where it started
        XCTAssertEqual(hp.noiseMode, .noiseCancelling)
        XCTAssertNil(hp.sonyTap)

        let text = report.text
        XCTAssertTrue(text.contains("Model WH-1000XM5 · firmware 2.5.1 · protocol v2"), text)
        XCTAssertTrue(text.contains("App 1.4 (11) · testFlight"))
        XCTAssertTrue(text.contains("Result: 5/5 OK"))
        XCTAssertTrue(text.contains("- none yet"))
        XCTAssertFalse(text.contains("Alex"))
        XCTAssertFalse(text.contains("AA:BB"))
        XCTAssertFalse(text.contains("EE:99"))
        // The capture masks names as runs of "x"; a one-letter name would match any word.
        for device in hp.pairedDevices where device.name.count > 2 { XCTAssertFalse(text.contains(device.name)) }
    }

    func testSelfTestReportsSilentAndIgnoringHeadphones() async throws {
        let (session, fake) = try selfTestSession()
        let hp = session.controller
        fake.answersDsee = false
        var report = await runSelfTest(hp, fake)
        XCTAssertEqual(report.steps.prefix(2).map(\.outcome), [.noAnswer, .noAnswer])
        XCTAssertTrue(report.text.contains("reported - → NO ANSWER"))

        fake.answersDsee = true
        fake.appliesDsee = false
        report = await runSelfTest(hp, fake)
        XCTAssertEqual(report.steps[0].outcome, .mismatch)
        XCTAssertEqual(report.steps[0].reported, "off")
        XCTAssertTrue(report.text.contains("expected on, reported off → MISMATCH"))
    }

    func testSelfTestListsRecentAutomaticSwitches() async throws {
        let (session, fake) = try selfTestSession()
        let date = Date(timeIntervalSince1970: 1_800_000_000)
        let switches = [AutoSwitchRecord(date: date, kind: .macAudio, seconds: 2.4, outcome: .landed),
                        AutoSwitchRecord(date: date, kind: .handoff, seconds: nil, outcome: .noLanding)]
        let text = await runSelfTest(session.controller, fake, switches: switches).text
        XCTAssertTrue(text.contains("Auto-switch (last 2):"))
        XCTAssertTrue(text.contains("audio to Mac: landed in 2.4 s"))
        XCTAssertTrue(text.contains("Mac handoff: did not land"))
    }

    func testSelfTestDoesNothingWithoutConnectedHeadphones() async {
        let session = SonySession()
        session.controller.buildChannel = .testFlight
        session.controller.disconnectSony()
        let report = await HardwareSelfTest(session.controller, pause: { _ in }, switches: { [] }).run()
        XCTAssertTrue(report.steps.isEmpty)
        XCTAssertTrue(report.text.contains("Not run"))
        XCTAssertTrue(session.payloads.isEmpty)
    }
}
