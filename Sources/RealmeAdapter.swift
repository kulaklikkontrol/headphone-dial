// Source:  [R] rahul19305/realme-buds-control, rev 4f67c98, MIT, read 2026-12-23: "I captured the app's
//          traffic with Android's Bluetooth HCI snoop log and decoded the protocol." Summarised in
//          docs/protocols/realme.md. Only protocol facts were taken; no code was copied.
// Scope:   realme Buds Air7 Pro only, the one model the source tested.
// Status:  EXPERIMENTAL - not tested on our own hardware. Off by default, own switch. LHDC (feature 18)
//          is left out: changing it makes the earbuds reconnect.
import Foundation

/// AA, length, 00 00, operation, type, sequence, payload length (u16 LE), payload. No checksum.
struct RealmeFrame: Equatable {
    var operation: UInt8
    var type: UInt8
    var sequence: UInt8
    var payload: [UInt8] = []

    static let maxLength = 1024   // our own sanity limit

    /// Payloads this app sends are short, so the length always fits the one byte form.
    var bytes: [UInt8] {
        [0xAA] + Self.encodedLength(7 + payload.count) + [0x00, 0x00, operation, type, sequence,
                                                           UInt8(payload.count & 0xFF), UInt8(payload.count >> 8)] + payload
    }

    private static func encodedLength(_ n: Int) -> [UInt8] {
        n < 0x80 ? [UInt8(n)] : [UInt8(n & 0x7F) | 0x80, UInt8(n >> 7)]
    }

    static func parseMany(_ buffer: inout [UInt8]) -> [RealmeFrame] {
        var out: [RealmeFrame] = []
        var i = 0
        while buffer.count - i >= 3 {
            guard buffer[i] == 0xAA else { i += 1; continue }
            let long = buffer[i + 1] & 0x80 != 0
            let length = long ? Int(buffer[i + 1] & 0x7F) | Int(buffer[i + 2]) << 7 : Int(buffer[i + 1])
            guard (7...maxLength).contains(length) else { i += 1; continue }
            let s = i + (long ? 3 : 2)
            guard buffer.count >= s + length else { break }
            guard Int(buffer[s + 5]) | Int(buffer[s + 6]) << 8 == length - 7 else { i += 1; continue }
            out.append(RealmeFrame(operation: buffer[s + 2], type: buffer[s + 3], sequence: buffer[s + 4],
                                   payload: Array(buffer[(s + 7)..<(s + length)])))
            i = s + length
        }
        while i < buffer.count, buffer[i] != 0xAA { i += 1 }
        buffer.removeFirst(i)
        return out
    }
}

@MainActor
final class RealmeAdapter: QueuedBrandAdapter, BrandControls {
    override class var kind: AdapterKind { .realme }
    override class var serviceUUID: String { "0000079A-D102-11E1-9B23-00025B00A5A5" }   // [R]
    override class var label: String { "realme" }

    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard ExperimentalAdapters.ownSwitchAllows(kind), id.isAudio,
              id.squashedName.contains("BUDSAIR7PRO"), !id.squashedName.contains("PRO+") else { return 0 }
        return id.serviceUUIDs.contains(serviceUUID) ? 60 : 55
    }

    let noiseChoices = [BrandChoice(id: 0x20, title: L("Gürültü engelleme: akıllı")), BrandChoice(id: 0x08, title: L("Gürültü engelleme: yüksek")),
                        BrandChoice(id: 0x10, title: L("Gürültü engelleme: orta")), BrandChoice(id: 0x04, title: L("Gürültü engelleme: düşük")),
                        BrandChoice(id: 0x02, title: L("Ortam sesi")), BrandChoice(id: 0x01, title: L("Kapalı"))]
    private(set) var noiseSelection: Int?
    func brandMode(_ id: Int) -> BrandMode? { [0x20: .adaptive, 0x08: .anc, 0x10: .anc, 0x04: .anc, 0x02: .ambient, 0x01: .off][id] }

    /// Feature IDs [R].
    static let features: [(id: UInt8, title: String)] = [
        (0x1B, L("Uzamsal ses")), (0x06, L("Oyun modu")), (0x11, L("Çoklu bağlantı")), (0x04, L("Kulak içi algılama")),
    ]
    private var values: [UInt8: Bool] = [:]
    private var buffer: [UInt8] = []

    var switches: [BrandSwitch] {
        Self.features.compactMap { f in values[f.id].map { BrandSwitch(id: Int(f.id), title: f.title, isOn: $0) } }
    }

    private func request(_ operation: UInt8, _ type: UInt8, _ payload: [UInt8] = []) -> Request {
        let seq = nextID()
        return Request(id: seq, bytes: RealmeFrame(operation: operation, type: type, sequence: seq, payload: payload).bytes)
    }

    private func readBattery() -> Request { request(0x06, 0x01) }
    private func readNoise() -> Request { request(0x0C, 0x01, [0x01, 0x01]) }
    private func readFeatures() -> Request { request(0x0D, 0x01, [UInt8(Self.features.count)] + Self.features.map(\.id)) }

    func selectNoise(_ id: Int) {
        guard channelOpen, noiseChoices.contains(where: { $0.id == id }) else { return }
        submit([request(0x04, 0x04, [0x01, 0x01, UInt8(id)]), readNoise()])
    }

    func setSwitch(_ id: Int, _ on: Bool) {
        guard channelOpen, let feature = UInt8(exactly: id), values[feature] != nil else { return }
        submit([request(0x03, 0x04, [feature, on ? 1 : 0]), readFeatures()])
    }

    override func channelDidOpen() -> [[UInt8]] {
        buffer = []
        return enqueue([readBattery(), readNoise(), readFeatures()])
    }

    override func vendorRefresh() -> [[UInt8]] { inFlight == nil ? enqueue([readBattery()]) : [] }

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        buffer += bytes
        var out: [[UInt8]] = []
        for frame in noted(RealmeFrame.parseMany(&buffer), { $0.bytes }) {
            let p = frame.payload
            switch frame.type {
            case 0x81 where answered(frame.sequence):
                if p.first == 0 { reply(frame.operation, Array(p.dropFirst())) } else {
                    logFailure("PROTOCOL_ERROR(\(p.first.map(String.init) ?? "-"))", L("kulaklık komutu kabul etmedi"))
                }
                out += next()
            case 0x84 where answered(frame.sequence): out += next()   // the read that follows brings the value
            case 0x02 where frame.operation == 0x04: event(p)
            default: break
            }
        }
        return out
    }

    private func reply(_ operation: UInt8, _ p: [UInt8]) {
        switch operation {
        case 0x06: battery(p)
        case 0x0C: noise(p)
        case 0x0D:
            for (id, value) in Self.pairs(p) where Self.features.contains(where: { $0.id == id }) && value <= 1 { values[id] = value == 1 }
        default: break
        }
    }

    private func event(_ p: [UInt8]) {
        switch p.first {
        case 0x01: battery(Array(p.dropFirst()))
        case 0x03: noise(Array(p.dropFirst()))
        case 0x05 where p.count >= 2 && p[1] <= 1: values[0x06] = p[1] == 1
        default: break
        }
    }

    /// count, then (ID, value) pairs; empty when the count does not fit.
    static func pairs(_ p: [UInt8]) -> [(UInt8, UInt8)] {
        guard let count = p.first, p.count >= 1 + Int(count) * 2 else { return [] }
        return (0..<Int(count)).map { (p[1 + $0 * 2], p[2 + $0 * 2]) }
    }

    /// 1 left, 2 right, 3 case. 0 means "not there" in the source.
    private func battery(_ p: [UInt8]) {
        var b = BatteryLevels()
        for (id, level) in Self.pairs(p) where (1...100).contains(level) {
            switch id {
            case 1: b.left = Int(level)
            case 2: b.right = Int(level)
            case 3: b.caseLevel = Int(level)
            default: break
            }
        }
        if !b.isEmpty { reportBattery(b) }
    }

    private func noise(_ p: [UInt8]) {
        guard p.count >= 3, p[0] == 1, p[1] == 1 else { return }
        noiseSelection = Int(p[2])
        log(String(format: L("gürültü modu %@"), noiseChoices.first { $0.id == Int(p[2]) }?.title ?? "\(p[2])"))
    }

    override func sessionEnded() {
        super.sessionEnded()
        buffer = []
        noiseSelection = nil
        values = [:]
    }
}
