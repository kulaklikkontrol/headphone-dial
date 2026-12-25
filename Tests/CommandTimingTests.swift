import XCTest

/// Commands from Shortcuts, Siri, widgets and rules can come before the headphones have answered the
/// reads sent on connecting, or for a setting they do not have.
@MainActor
final class CommandTimingTests: XCTestCase {
    private var session: SonySession!
    private var hp: HeadphoneController { session.controller }

    override func setUp() async throws {
        session = SonySession()
        // The repeated battery reads would go unacknowledged here and end the session.
        hp.sonyLane.startTimer = { _, _ in {} }
    }
    override func tearDown() async throws { hp.disconnectSony() }

    private func error(_ command: RemoteCommand) async -> CommandError? {
        do { try await hp.perform(command); return nil } catch { return error as? CommandError }
    }

    /// Runs `command`, delivers `answer` a moment later, and returns what went out.
    private func run(_ command: RemoteCommand, answer: [UInt8]) async throws -> [[UInt8]] {
        session.clear()
        let hp = self.hp
        let running = Task { try await hp.perform(command) }
        try await Task.sleep(nanoseconds: 150_000_000)
        XCTAssertEqual(session.payloads, [], "Nothing goes out before the headphones have answered")
        session.device(answer)
        try await running.value
        session.drain()
        return session.payloads
    }

    func testCommandsRightAfterConnectingWaitForTheAnswer() async throws {
        session.connect()
        XCTAssertNil(hp.noiseMode)
        let mode = try await run(.setMode("ambient"), answer: [0x67, 0x17, 0x01, 0x01, 0x00, 0x00, 0x14])
        XCTAssertEqual(mode, [[0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x14]])
        XCTAssertNil(hp.speakToChat)
        let chat = try await run(.setSpeakToChat(false), answer: [0xf7, 0x0c, 0x00, 0x01])
        XCTAssertEqual(chat, [[0xf8, 0x0c, 0x01, 0x01]])
        XCTAssertEqual(hp.speakToChat, false)
    }

    func testCommandsForSettingsTheHeadphonesDoNotHaveSendNothing() async {
        session.connect()
        session.clear()
        for command: RemoteCommand in [.setMode("ambient"), .cycleMode, .setNoiseCancelling(true), .setAmbientLevel(5),
                                       .setEqPreset(0x10), .setSpeakToChat(true)] {
            let thrown = await error(command)
            XCTAssertEqual(thrown, .notSupported, "\(command)")
        }
        hp.performHotKey(.cycleMode)
        hp.performHotKey(.nextEq)
        XCTAssertTrue(session.payloads.isEmpty)
        XCTAssertNil(hp.noiseMode)
        XCTAssertNil(hp.eqPreset)
    }

    func testProfileAppliesOnlyWhatTheHeadphonesHave() {
        session.connect()
        var p = HeadphoneProfile(name: "XM5", symbol: "star")
        p.noiseMode = .ambient
        p.eqPreset = 0xa0
        p.eqSteps = [4, 1, 2, 3, 4, 5]                  // Clear Bass and five bands
        p.speakToChat = true
        XCTAssertEqual(session.sent { hp.apply(p) }, [], "Nothing reported yet")

        hp.eqPreset = .manual                           // ten bands, no Clear Bass (WH-1000XM6)
        hp.eqPresets = EqualizerPreset.xm6Defaults
        hp.eqBands = Array(repeating: 0, count: 10)
        hp.eqHasClearBass = false
        XCTAssertFalse(session.sent { hp.apply(p) }.contains { $0.first == 0x58 && $0.last == 5 }, "Six values do not fit ten bands")
        XCTAssertEqual(hp.eqBands.count, 10)

        hp.eqBands = [0, 0, 0, 0, 0]
        hp.eqHasClearBass = true
        XCTAssertEqual(session.sent { hp.apply(p) }, [[0x58, 0x00, 0xa0, 0x06, 14, 11, 12, 13, 14, 15]])
        XCTAssertEqual(hp.clearBass, 4)
    }

    /// The report about an intermediate position came just before the slider was released and was sent back.
    func testAReportDoesNotMoveTheAmbientSliderWhileItIsHeld() {
        session.connect()
        session.device([0x67, 0x17, 0x01, 0x01, 0x01, 0x00, 0x05])
        XCTAssertEqual(hp.ambientLevel, 5)
        hp.ambientSliderEditing(true)
        hp.ambientLevel = 18
        session.device([0x67, 0x17, 0x01, 0x01, 0x01, 0x00, 0x0e])
        XCTAssertEqual(hp.ambientLevel, 18)
        let sent = session.sent { hp.ambientSliderEditing(false) }
        XCTAssertEqual(sent.last?.last, 18)
        session.device([0x67, 0x17, 0x01, 0x01, 0x01, 0x00, 0x09])
        XCTAssertEqual(hp.ambientLevel, 9, "released: the headphones' button moves it again")
        hp.ambientSliderEditing(true)
        hp.ambientSliderGone()
        session.device([0x67, 0x17, 0x01, 0x01, 0x01, 0x00, 0x0b])
        XCTAssertEqual(hp.ambientLevel, 11)
    }

    /// Ambient first, then noise cancelling: the level left in the profile is not shown there.
    func testANoiseCancellingProfileLeavesTheAmbientLevelAlone() {
        session.connect()
        session.device([0x67, 0x17, 0x01, 0x01, 0x01, 0x01, 0x12])
        XCTAssertEqual(hp.ambientLevel, 18)
        XCTAssertTrue(hp.focusOnVoice)
        hp.apply(HeadphoneProfile(name: "x", symbol: "star", noiseMode: .noiseCancelling, ambientLevel: 10, focusOnVoice: false))
        XCTAssertEqual(hp.noiseMode, .noiseCancelling)
        XCTAssertEqual(hp.ambientLevel, 18)
        XCTAssertTrue(hp.focusOnVoice)
        hp.apply(HeadphoneProfile(name: "x", symbol: "star", noiseMode: .ambient, ambientLevel: 10, focusOnVoice: false))
        XCTAssertEqual(hp.ambientLevel, 10)
        XCTAssertFalse(hp.focusOnVoice)
    }

    func testPlayOnMacConnectsHeadphonesThatAreElsewhere() async throws {
        var pulls = 0
        hp.state = .disconnected(nil)
        do {
            try await hp.performPlayOnMac(canPull: { false }, pull: { pulls += 1 })
            XCTFail("No headphones to bring over")
        } catch { XCTAssertEqual(error as? CommandError, .notConnected) }
        XCTAssertEqual(pulls, 0)

        let session = self.session!
        try await hp.performPlayOnMac(canPull: { true }, pull: { pulls += 1; session.connect() })
        XCTAssertEqual(pulls, 1)
        XCTAssertEqual(hp.state, .connected)
    }

    func testEachBatteryLimitAlertsOnce() {
        func alerts(_ levels: [Int]) -> [Int] {
            var last = 100
            return levels.compactMap { level in
                let limit = HeadphoneController.batteryAlertLimit(level: level, lastAlert: last)
                if let limit { last = limit }
                return limit
            }
        }
        XCTAssertEqual(alerts([4, 4, 3, 2]), [5], "Connected at 4%: one alert, not three")
        XCTAssertEqual(alerts([26, 20, 19, 11, 10, 9, 6, 5, 4]), [20, 10, 5])
        XCTAssertEqual(alerts([9, 12, 9]), [10])
        XCTAssertEqual(alerts([80, 21]), [])
    }
}
