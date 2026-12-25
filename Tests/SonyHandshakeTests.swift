import XCTest

/// An attempt whose opening request goes unanswered must never stay on "Connecting".
@MainActor
final class SonyHandshakeTests: XCTestCase {
    private let currentStart: [UInt8] = [0x01, 0, 3, 0, 0x20, 0x16, 0, 0]
    private let opening: [UInt8] = [0, 0]
    var clock: ManualScheduler!
    var session: SonySession!
    var hp: HeadphoneController { session.controller }

    override func setUp() async throws {
        clock = ManualScheduler()
        session = SonySession()
        let clock = clock!
        let startTimer: AutoConnectJobs.StartTimer = { delay, body in
            var live = true
            clock.schedule(delay) { if live { body() } }
            return { live = false }
        }
        hp.connectJobs = AutoConnectJobs(startTimer: startTimer)
        hp.sonyLane.startTimer = startTimer
    }

    private func advance(_ seconds: TimeInterval) {
        for _ in 0..<Int((seconds * 10).rounded()) { clock.advance(0.1) }
    }

    private var openings: Int { session.payloads.filter { $0 == opening }.count }

    func testUnacknowledgedOpeningRequestIsSentAgainThenEnds() {
        session.begin()
        XCTAssertEqual(openings, 1)
        advance(1.5)
        XCTAssertEqual(openings, 2, "No ACK within 1.5 s repeats the opening request")
        XCTAssertEqual(session.commands.map(\.sequence), [0, 0], "A repeat keeps the unacknowledged sequence")
        advance(1.5)
        XCTAssertEqual(hp.state, .connecting)
        advance(1.5)
        XCTAssertEqual(hp.state, .disconnected("Kulaklık kontrol kanalı yanıt vermedi."))
    }

    func testAcknowledgedButUnansweredOpeningRequestIsRetriedAndTimesOut() {
        session.begin()
        session.acknowledge()
        advance(2.9)
        XCTAssertEqual(openings, 1)
        advance(0.1)
        XCTAssertEqual(openings, 2)
        session.acknowledge()
        advance(3)
        XCTAssertEqual(openings, 3)
        session.acknowledge()
        advance(1.9)
        XCTAssertEqual(hp.state, .connecting)
        advance(0.1)
        XCTAssertEqual(hp.state, .disconnected("Kulaklık kontrol kanalı yanıt vermedi."))
        XCTAssertTrue(hp.logLines.contains { $0.contains("8 sn") })
    }

    func testAnswerToRepeatedOpeningRequestConnectsAndStopsRetries() {
        session.begin()
        session.acknowledge()
        advance(3)
        session.acknowledge()
        session.device(currentStart)
        session.drain()
        session.device([0x23, 0x00, 0x27, 0x00], sequence: 1)
        XCTAssertEqual(hp.state, .connected)
        XCTAssertEqual(hp.sonyFailedHandshakes, 0)
        advance(20)
        XCTAssertEqual(openings, 2)
        XCTAssertEqual(hp.state, .connected)
    }

    func testRFCOMMThatNeverOpensEndsAfterEightSeconds() {
        session.clear()
        hp.prepareSony(identity: DeviceIdentity(name: "WH-1000XM5", address: "AA:BB:CC:DD:EE:99", isAudio: true))
        advance(7.9)
        XCTAssertEqual(hp.state, .connecting)
        XCTAssertTrue(session.written.isEmpty, "Nothing is written before the channel opens")
        advance(0.1)
        XCTAssertEqual(hp.state, .disconnected("Kulaklık kontrol kanalı yanıt vermedi."))
    }

    func testRepeatedFailedHandshakesBackOffThenStopWithClearMessage() {
        XCTAssertEqual(HeadphoneController.sonyReconnectDelay(afterFailedHandshakes: 0), 5)
        XCTAssertEqual(HeadphoneController.sonyReconnectDelay(afterFailedHandshakes: 1), 5)
        XCTAssertEqual(HeadphoneController.sonyReconnectDelay(afterFailedHandshakes: 2), 15)
        XCTAssertEqual(HeadphoneController.sonyReconnectDelay(afterFailedHandshakes: 3), 45)
        XCTAssertNil(HeadphoneController.sonyReconnectDelay(afterFailedHandshakes: 4))
        for attempt in 1...4 {
            session.begin()
            advance(8)
            XCTAssertEqual(hp.sonyFailedHandshakes, attempt)
        }
        guard case .disconnected(let reason?) = hp.state else { return XCTFail("Attempt must end") }
        XCTAssertTrue(reason.contains("Bağlan"), reason)
        XCTAssertTrue(hp.logLines.contains { $0.contains("Otomatik yeniden bağlanma durduruldu") })
    }

    private var batteryReads: Int { session.payloads.filter { $0 == [0x22, 0x00] }.count }

    func testUnansweredBatteryReadIsRepeatedSoonAfterConnecting() {
        session.connect()
        XCTAssertEqual(batteryReads, 1)
        XCTAssertNil(hp.battery)
        advance(1.9)
        XCTAssertEqual(batteryReads, 1)
        advance(0.1)
        XCTAssertEqual(batteryReads, 2)
        session.drain()
        session.device([0x23, 0x00, 0x27, 0x00], sequence: 1)
        XCTAssertEqual(hp.battery, 39)
        advance(30)
        XCTAssertEqual(batteryReads, 2, "An answered read is not repeated")
    }

    /// Hardware test 2026-12-23: when the firmware read was acknowledged late, the battery read went out
    /// with the same sequence bit and the WH-1000XM5 dropped it as a repeat.
    func testLateAcknowledgementOfFirmwareReadDoesNotLoseTheBatteryRead() {
        session.begin()
        session.acknowledge()
        session.device(currentStart)
        XCTAssertEqual(session.payloads.last, [0x04, 0x02])
        let sequence = session.commands.last!.sequence

        advance(1.5)
        XCTAssertEqual(session.payloads.suffix(2), [[0x04, 0x02], [0x04, 0x02]], "The same read is repeated first")
        XCTAssertEqual(session.commands.last?.sequence, sequence)

        session.device([], kind: .ack, sequence: 1 - sequence)
        XCTAssertEqual(session.payloads.last, [0x22, 0x00])
        XCTAssertEqual(session.commands.last?.sequence, 1 - sequence, "The battery read is a new command")

        let sent = session.payloads.count
        session.device([], kind: .ack, sequence: 1 - sequence)
        XCTAssertEqual(session.payloads.count, sent, "A second acknowledgement of the repeat releases nothing")
        session.device([], kind: .ack, sequence: sequence)
        XCTAssertEqual(session.payloads.last, [0x12, 0x02])
    }

    func testReadIsRepeatedOnlyOnceBeforeMovingOn() {
        session.begin()
        session.acknowledge()
        session.device(currentStart)
        advance(3)
        XCTAssertEqual(session.payloads.suffix(3), [[0x04, 0x02], [0x04, 0x02], [0x22, 0x00]])
        XCTAssertEqual(hp.state, .connected)
    }

    func testAnsweredBatteryReadIsNotRepeated() {
        session.connect()
        session.device([0x23, 0x00, 0x27, 0x00], sequence: 1)
        advance(30)
        XCTAssertEqual(batteryReads, 1)
    }

    func testBatteryReadRepeatsAreLimitedAndEndWithTheSession() {
        session.connect()
        for _ in 0..<30 { advance(1); session.drain() }
        XCTAssertEqual(batteryReads, 4)
        XCTAssertEqual(hp.state, .connected)

        session.connect()
        hp.disconnectSony()
        advance(30)
        XCTAssertEqual(batteryReads, 1)
    }

    func testDroppedConnectedSessionDoesNotCountAsFailedHandshake() {
        session.begin()
        advance(8)
        XCTAssertEqual(hp.sonyFailedHandshakes, 1)
        session.connect()
        XCTAssertEqual(hp.sonyFailedHandshakes, 0)
        hp.handle(.closed("RFCOMM lost"))
        XCTAssertEqual(hp.sonyFailedHandshakes, 0)
        XCTAssertEqual(hp.state, .disconnected("RFCOMM lost"))
    }
}
