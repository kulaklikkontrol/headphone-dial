// Source:  [T] davedumto/Hush, rev 2a93958, Apache-2.0, read 2026-12-23: "built entirely from observing
//          this app author's own headphones' real Bluetooth traffic". Summarised in docs/protocols/jbl.md,
//          section B. Only protocol facts were taken; no code was copied.
// Scope:   JBL Tune 770NC and Tune 670NC, the two models the source tested. Another protocol than
//          the JBL LIVE 770NC's (JBLAdapter.swift).
// Status:  EXPERIMENTAL - not tested on our own hardware. Off by default (JBL switch). Left out on
//          purpose: EQ presets (long opaque blocks written to the headphones' memory, no read back),
//          power off, and voice prompts (the reply does not say which state was set).
import Foundation

/// 05, type, length (u16 LE, covers the ID), ID (u16 LE), payload. No checksum.
struct RACEFrame: Equatable {
    enum Kind: UInt8 { case command = 0x5A, response = 0x5B, event = 0x5C, status = 0x5D }

    var kind: Kind
    var id: UInt16
    var payload: [UInt8] = []

    static let maxPayload = 1024   // our own sanity limit

    var bytes: [UInt8] {
        let length = payload.count + 2
        return [0x05, kind.rawValue, UInt8(length & 0xFF), UInt8(length >> 8), UInt8(id & 0xFF), UInt8(id >> 8)] + payload
    }

    static func parseMany(_ buffer: inout [UInt8]) -> [RACEFrame] {
        var out: [RACEFrame] = []
        var i = 0
        while buffer.count - i >= 6 {
            let length = Int(buffer[i + 2]) | Int(buffer[i + 3]) << 8
            guard buffer[i] == 0x05, let kind = Kind(rawValue: buffer[i + 1]),
                  (2...maxPayload + 2).contains(length) else { i += 1; continue }
            let end = i + 4 + length
            guard buffer.count >= end else { break }
            out.append(RACEFrame(kind: kind, id: UInt16(buffer[i + 4]) | UInt16(buffer[i + 5]) << 8,
                                 payload: Array(buffer[(i + 6)..<end])))
            i = end
        }
        while i < buffer.count, buffer[i] != 0x05 { i += 1 }
        buffer.removeFirst(i)
        return out
    }
}

@MainActor
final class JBLTuneAdapter: QueuedBrandAdapter, BrandControls {
    override class var kind: AdapterKind { .jbl }
    /// The source names the record, not its service UUID.
    override class var recordNames: [String?] { ["Airoha_APP"] }
    override class var label: String { "JBL Tune" }

    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard ExperimentalAdapters.ownSwitchAllows(kind), id.isAudio,
              id.squashedName.contains("TUNE770NC") || id.squashedName.contains("TUNE670NC") else { return 0 }
        return 55
    }

    enum ID {
        static let noise: UInt16 = 0x0E06
        static let noiseEvent: UInt16 = 0x0901
        static let battery: UInt16 = 0x0CD6
        static let volumeLimit: UInt16 = 0x0015
    }

    /// Mode byte in the event → payload of the command that selects it.
    static let noisePayloads: [Int: [UInt8]] = [
        0x01: [0x00, 0x0A, 0x01, 0x00], 0x0A: [0x00, 0x0A, 0x0A, 0x04],
        0x09: [0x00, 0x0A, 0x09, 0x04], 0x00: [0x00, 0x0B],
    ]

    let noiseChoices = [BrandChoice(id: 0x01, title: "ANC"), BrandChoice(id: 0x0A, title: "Ambient Aware"),
                        BrandChoice(id: 0x09, title: "TalkThru"), BrandChoice(id: 0x00, title: L("Kapalı"))]
    private(set) var noiseSelection: Int?
    func brandMode(_ id: Int) -> BrandMode? { [0x01: .anc, 0x0A: .ambient, 0x09: .extra("TalkThru"), 0x00: .off][id] }
    private var buffer: [UInt8] = []
    private var volumeLimit: Bool?

    /// The source captured the limiter on the 670NC only.
    private var hasLimiter: Bool { identity.squashedName.contains("TUNE670NC") }

    var switches: [BrandSwitch] {
        hasLimiter && channelOpen ? [BrandSwitch(id: Int(ID.volumeLimit), title: L("Ses sınırlayıcı"), isOn: volumeLimit)] : []
    }

    func selectNoise(_ id: Int) {
        guard let payload = Self.noisePayloads[id] else { return }
        send(ID.noise, payload)
    }

    func setSwitch(_ id: Int, _ on: Bool) {
        guard hasLimiter, id == Int(ID.volumeLimit) else { return }
        send(ID.volumeLimit, [on ? 1 : 0])
    }

    private func send(_ id: UInt16, _ payload: [UInt8]) {
        submit([Request(id: UInt8(id & 0xFF), bytes: RACEFrame(kind: .command, id: id, payload: payload).bytes)])
    }

    /// The battery request was captured, but whether every firmware answers it is not known: no reply is awaited.
    override func channelDidOpen() -> [[UInt8]] {
        buffer = []
        return [Self.batteryRead]
    }

    private static let batteryRead = RACEFrame(kind: .command, id: ID.battery, payload: [0x00]).bytes

    /// Without this the level from the moment of connecting would stay for hours.
    override func vendorRefresh() -> [[UInt8]] { [Self.batteryRead] }

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        buffer += bytes
        var out: [[UInt8]] = []
        for frame in noted(RACEFrame.parseMany(&buffer), { $0.bytes }) {
            let p = frame.payload
            switch (frame.kind, frame.id) {
            case (.event, ID.noiseEvent) where p.count == 4 && Array(p.prefix(3)) == [0x05, 0x00, 0x00]:
                noiseSelection = Int(p[3])
                log(String(format: L("gürültü modu %@"), noiseChoices.first { $0.id == Int(p[3]) }?.title ?? "\(p[3])"))
            case (.status, ID.battery), (.response, ID.battery):
                // The source does not trust a reading of 0.
                guard p.count >= 3, (1...100).contains(p[2]) else { continue }
                reportBattery(BatteryLevels(main: Int(p[2])))
            case (.response, ID.noise):   // received, not applied yet: only the event changes what is shown
                if answered(UInt8(ID.noise & 0xFF)) { out += next() }
            case (.response, ID.volumeLimit):
                guard answered(UInt8(ID.volumeLimit)) else { continue }
                if p.count == 2, p[1] <= 1 { volumeLimit = p[1] == 1 }
                out += next()
            default: break
            }
        }
        return out
    }

    override func sessionEnded() {
        super.sessionEnded()
        buffer = []
        noiseSelection = nil
        volumeLimit = nil
    }
}
