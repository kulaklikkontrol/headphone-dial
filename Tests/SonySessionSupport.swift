import XCTest

/// Test endpoint for the new control session. ACKs are delivered independently of feature replies.
@MainActor
final class SonySession {
    let controller: HeadphoneController
    var written: [[UInt8]] = []
    var acceptsWrites = true
    private var nextAcknowledgement = 0

    init(_ controller: HeadphoneController? = nil) {
        if let controller {
            self.controller = controller
        } else {
            let previous = HeadphoneController.previewMode
            HeadphoneController.previewMode = true
            self.controller = HeadphoneController()
            HeadphoneController.previewMode = previous
        }
        self.controller.link.writeOverride = { [weak self] bytes in
            guard let self else { return false }
            self.written.append(bytes)
            return self.acceptsWrites
        }
    }

    var commands: [SonyFrame] {
        var parser = SonyFrameParser()
        return written.flatMap { parser.consume($0) }
            .compactMap { try? $0.get() }.filter { $0.kind != .ack }
    }

    var payloads: [[UInt8]] { commands.map(\.payload) }

    func clear() {
        written.removeAll()
        nextAcknowledgement = 0
    }

    func begin(name: String = "WH-1000XM5") {
        clear()
        controller.disconnectSony()
        controller.prepareSony(identity: DeviceIdentity(name: name, address: "AA:BB:CC:DD:EE:99", isAudio: true))
        controller.handle(.opened)
    }

    func connect() {
        begin()
        acknowledge()
        device([0x01, 0x00, 0x03, 0x00, 0x20, 0x16, 0x00, 0x00])
        drain()
    }

    func acknowledge(sequence: UInt8? = nil) {
        guard commands.indices.contains(nextAcknowledgement) else { return }
        let sent = commands[nextAcknowledgement]
        nextAcknowledgement += 1
        device([], kind: .ack, sequence: sequence ?? (1 - sent.sequence))
    }

    func device(_ payload: [UInt8], kind: SonyFrame.Kind = .primary, sequence: UInt8 = 0) {
        let frame = SonyFrame(kind: kind, sequence: sequence, payload: payload)
        guard let bytes = frame.encoded() else {
            XCTFail("Invalid test frame")
            return
        }
        controller.handle(.data(bytes))
    }

    func drain(acknowledgingFrom first: Int? = nil) {
        if let first { nextAcknowledgement = first }
        while nextAcknowledgement < commands.count {
            guard nextAcknowledgement < 128 else { XCTFail("Commands did not drain"); return }
            acknowledge()
        }
    }

    func sent(_ body: () -> Void) -> [[UInt8]] {
        clear()
        body()
        drain()
        return payloads
    }
}
