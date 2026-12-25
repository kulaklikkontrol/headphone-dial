import XCTest

/// The command order while an acknowledgement is late or missing. `Headphones` behaves like the
/// WH-1000XM5 in the hardware test of 23.12.2026: a frame with the sequence bit it has already seen
/// is acknowledged and dropped.
@MainActor
final class SonyCommandLaneTests: XCTestCase {
    @MainActor
    private final class Headphones {
        let lane = SonyCommandLane()
        let clock = ManualScheduler()
        var received: [SonyFrame] = []
        var applied: [[UInt8]] = []
        var held: [UInt8] = []
        var stalls = 0
        /// How the next frames are treated; `.answer` once the list is empty.
        enum Fate { case answer, holdAcknowledgement, loseFrame, loseAcknowledgement }
        var fates: [Fate] = []
        private var expected: UInt8 = 0

        init() {
            lane.startTimer = { [clock] delay, body in
                var live = true
                clock.schedule(delay) { if live { body() } }
                return { live = false }
            }
            lane.livenessProbe = { SonyFeatures.firmwareRead }
            lane.stalled = { [weak self] in self?.stalls += 1 }
            lane.send = { [weak self] frame in self?.receive(frame); return true }
        }

        private func receive(_ frame: SonyFrame) {
            received.append(frame)
            let fate = fates.isEmpty ? .answer : fates.removeFirst()
            if fate == .loseFrame { return }
            if frame.sequence == expected {
                applied.append(frame.payload)
                expected = 1 - expected
            }
            let acknowledgement = 1 - frame.sequence
            switch fate {
            case .holdAcknowledgement: held.append(acknowledgement)
            case .loseAcknowledgement, .loseFrame: break
            case .answer: clock.schedule(0.05) { [lane] in lane.acknowledge(nextSequence: acknowledgement) }
            }
        }

        func deliverHeldAcknowledgements() {
            let late = held
            held.removeAll()
            late.forEach { lane.acknowledge(nextSequence: $0) }
        }

        func run(_ seconds: Double) { for _ in 0..<Int((seconds * 20).rounded()) { clock.advance(0.05) } }
    }

    private let first = SonyRequest([0xe8, 1, 1]), second = SonyRequest([0xd8, 0xd2, 0, 1]), third = SonyRequest([0xf8, 5, 1])
    private func settings(_ payloads: [[UInt8]]) -> [[UInt8]] { payloads.filter { $0 != SonyFeatures.firmwareRead.payload } }

    func testCommandsBehindALateAcknowledgementAreNotLost() {
        let hp = Headphones()
        hp.fates = [.holdAcknowledgement]
        hp.lane.enqueue([first, second, third])
        hp.run(1.52)
        hp.deliverHeldAcknowledgements()
        hp.run(3)
        XCTAssertEqual(settings(hp.applied), [first, second, third].map(\.payload))
        XCTAssertEqual(settings(hp.received.map(\.payload)), [first, second, third].map(\.payload), "A setting is sent once")
        XCTAssertEqual(hp.stalls, 0)
    }

    /// The late acknowledgement arrives together with the one for the read; the second must not
    /// count for the command that follows.
    func testAcknowledgementOfTheReadDoesNotReleaseTheCommandAfterNext() {
        let hp = Headphones()
        hp.fates = [.holdAcknowledgement, .holdAcknowledgement]
        hp.lane.enqueue([first])
        hp.run(1.6)
        XCTAssertEqual(hp.received.last?.payload, SonyFeatures.firmwareRead.payload)
        hp.lane.enqueue([second, third])
        hp.deliverHeldAcknowledgements()
        hp.run(3)
        XCTAssertEqual(settings(hp.applied), [first, second, third].map(\.payload))
        XCTAssertEqual(hp.stalls, 0)
    }

    func testCommandsBehindALostAcknowledgementAreNotLost() {
        for lost in [Headphones.Fate.loseAcknowledgement, .loseFrame] {
            let hp = Headphones()
            hp.fates = [lost]
            hp.lane.enqueue([first, second, third])
            hp.run(4)
            let expected = lost == .loseFrame ? [second, third] : [first, second, third]
            XCTAssertEqual(settings(hp.applied), expected.map(\.payload))
            XCTAssertEqual(hp.received[1].sequence, hp.received[0].sequence)
        }
    }

    func testCommandsSurviveTwoMissingAcknowledgements() {
        let hp = Headphones()
        hp.fates = [.loseAcknowledgement, .loseAcknowledgement]
        hp.lane.enqueue([first, second, third])
        hp.run(5)
        XCTAssertEqual(settings(hp.applied), [first, second, third].map(\.payload))
        XCTAssertEqual(hp.stalls, 0)
    }

    func testAReadThatIsNeverAcknowledgedDoesNotBlockTheOthers() {
        let hp = Headphones(), unknown = SonyRequest([0x99, 1], isRead: true)
        hp.fates = [.loseFrame, .loseFrame]
        hp.lane.enqueue([unknown, first, second])
        hp.run(5)
        XCTAssertEqual(hp.received.prefix(3).map(\.payload), [unknown.payload, unknown.payload, SonyFeatures.firmwareRead.payload])
        XCTAssertEqual(settings(hp.applied), [first, second].map(\.payload))
        XCTAssertEqual(hp.stalls, 0)
    }

    func testThreeMissesStillReportAStalledStreamOnce() {
        let hp = Headphones()
        hp.fates = Array(repeating: .loseFrame, count: 9)
        hp.lane.enqueue([first, second])
        hp.run(10)
        XCTAssertEqual(hp.stalls, 1)
        XCTAssertEqual(hp.received.count, 3)
        XCTAssertEqual(settings(hp.received.map(\.payload)), [first.payload])
    }
}
