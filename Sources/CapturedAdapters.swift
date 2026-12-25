// Experimental adapters whose sources state that the protocol was worked out from the author's own
// Bluetooth captures, plus the controls section they share with JBL. No code was copied, only facts.
// Sources (read 2026-12-23, summarised in docs/protocols):
//   [NA] arslanovngc/nada, rev 415eb84, MIT, CMF Buds Pro 2 fw 1.0.1.74   → nothing-cmf.md
//   [RB] NeiDev-png/redmi_buds_control, rev 87300d9, MIT, REDMI Buds 8 Pro → redmi.md
// Status: EXPERIMENTAL - not tested on our own hardware. Off by default, own switch. Only the
// commands listed in the notes are ever sent, and only to the one model each source tested.
import SwiftUI

// MARK: - Controls shared by the adapters

struct BrandChoice: Equatable, Identifiable {
    var id: Int
    var title: String
}

struct BrandSwitch: Equatable, Identifiable {
    var id: Int
    var title: String
    /// nil: the headphones have not said yet.
    var isOn: Bool?
}

/// What the "Headphones" tab can change through an experimental adapter. Values shown are the ones
/// the headphones reported, never the ones that were only sent.
@MainActor
protocol BrandControls: VendorLayerAdapter {
    var noiseChoices: [BrandChoice] { get }
    var noiseSelection: Int? { get }
    func selectNoise(_ id: Int)
    /// The catalog's mode for a noise choice, to mark it on the Sound tab.
    func brandMode(_ id: Int) -> BrandMode?
    var presetChoices: [BrandChoice] { get }
    var presetSelection: Int? { get }
    func selectPreset(_ id: Int)
    var switches: [BrandSwitch] { get }
    func setSwitch(_ id: Int, _ on: Bool)
}

extension BrandControls {
    func brandMode(_ id: Int) -> BrandMode? { nil }
    var presetChoices: [BrandChoice] { [] }
    var presetSelection: Int? { nil }
    func selectPreset(_ id: Int) {}
    var switches: [BrandSwitch] { [] }
    func setSwitch(_ id: Int, _ on: Bool) {}
}

struct BrandControlsSection<Adapter: BrandControls>: View {
    @ObservedObject var adapter: Adapter

    var body: some View {
        if adapter.channelOpen {
            Section {
                if !adapter.noiseChoices.isEmpty {
                    picker(L("Gürültü modu"), adapter.noiseChoices, adapter.noiseSelection) { adapter.selectNoise($0) }
                }
                if adapter.presetSelection != nil {
                    picker(L("Ekolayzer"), adapter.presetChoices, adapter.presetSelection) { adapter.selectPreset($0) }
                }
                ForEach(adapter.switches) { s in
                    if let isOn = s.isOn {
                        Toggle(isOn: Binding(get: { isOn }, set: { adapter.setSwitch(s.id, $0) })) { Text(verbatim: s.title) }
                    } else {
                        picker(s.title, [BrandChoice(id: 1, title: L("Açık")), BrandChoice(id: 0, title: L("Kapalı"))], nil) { adapter.setSwitch(s.id, $0 == 1) }
                    }
                }
            } header: {
                HStack { Text(verbatim: type(of: adapter).label); ExperimentalBadge() }
            } footer: {
                Text("Kulaklığın bildirdiği değerler gösterilir. Donanımda test edilmedi.").font(.caption)
            }
        }
    }

    private func picker(_ title: String, _ choices: [BrandChoice], _ selection: Int?, _ set: @escaping (Int) -> Void) -> some View {
        RowPicker(Text(verbatim: title), selection: Binding<Int?>(get: { selection }, set: { if let id = $0 { set(id) } })) {
            if !choices.contains(where: { $0.id == selection }) { Text(verbatim: "—").tag(selection) }
            ForEach(choices) { Text(verbatim: $0.title).tag(Optional($0.id)) }
        }
    }
}

// MARK: - One request at a time

/// Sends a request only after the one before it was answered or timed out.
@MainActor
class QueuedBrandAdapter: VendorSessionAdapter {
    struct Request: Equatable {
        var id: UInt8
        var bytes: [UInt8]
        /// False for a write the headphones do not answer: the next request follows at once.
        var expectsReply = true
    }

    private(set) var inFlight: Request?
    private var queue: [Request] = []
    private var counter: UInt8 = 0

    func nextID() -> UInt8 {
        counter = counter == .max ? 1 : counter + 1
        return counter
    }

    /// Adds requests and returns what goes on the wire now.
    func enqueue(_ requests: [Request]) -> [[UInt8]] {
        queue += requests
        return next()
    }

    /// For calls from the UI, which are not inside an event handler that sends the returned frames.
    func submit(_ requests: [Request]) {
        guard channelOpen else { return }
        stateWillChange()
        for frame in enqueue(requests) where !link.write(frame) {
            log(String(format: L("⚠︎ yazılamadı: %@"), Self.hex(frame)))
        }
    }

    /// True when `id` answers the request in flight.
    func answered(_ id: UInt8) -> Bool {
        guard inFlight?.id == id else { return false }
        inFlight = nil
        replyReceived()
        return true
    }

    func next() -> [[UInt8]] {
        var out: [[UInt8]] = []
        while inFlight == nil, !queue.isEmpty {
            let request = queue.removeFirst()
            out.append(request.bytes)
            guard request.expectsReply else { continue }
            inFlight = request
            awaitReply()
        }
        return out
    }

    override func requestTimedOut() -> [[UInt8]] { inFlight = nil; return next() }
    override func sessionEnded() { inFlight = nil; queue = [] }
}

// MARK: - CMF Buds Pro 2

/// [NA] 55 60 01, command (u16 LE), length (u16 LE), operation id, payload, CRC-16/MODBUS (LE).
/// The CRC covers header and payload towards the earbuds, only the payload from them.
struct CMFFrame: Equatable {
    var command: UInt16
    var operation: UInt8
    var payload: [UInt8] = []

    static let headerLength = 8
    static let maxPayload = 1024   // our own sanity limit

    static func crc(_ bytes: [UInt8]) -> UInt16 {
        bytes.reduce(UInt16(0xFFFF)) { sum, byte in
            (0..<8).reduce(sum ^ UInt16(byte)) { v, _ in v & 1 == 1 ? v >> 1 ^ 0xA001 : v >> 1 }
        }
    }

    var bytes: [UInt8] {
        let head = [0x55, 0x60, 0x01] + Self.le(command) + Self.le(UInt16(payload.count)) + [operation] + payload
        return head + Self.le(Self.crc(head))
    }

    /// Takes complete frames off the front of `buffer`. Frames with a wrong CRC are skipped; the
    /// batched ones (55 00 01, no CRC) are taken off and dropped, their content is not documented.
    static func parseMany(_ buffer: inout [UInt8]) -> [CMFFrame] {
        var out: [CMFFrame] = []
        var i = 0
        while buffer.count - i >= headerLength {
            let batched = buffer[i + 1] == 0x00
            let length = Int(buffer[i + 5]) | Int(buffer[i + 6]) << 8
            guard buffer[i] == 0x55, batched || buffer[i + 1] == 0x60, buffer[i + 2] == 0x01,
                  length <= maxPayload else { i += 1; continue }
            let end = i + headerLength + length
            guard buffer.count >= end + (batched ? 0 : 2) else { break }
            if batched { i = end; continue }
            let payload = Array(buffer[(i + headerLength)..<end])
            guard le(crc(payload)) == Array(buffer[end..<end + 2]) else { i += 1; continue }
            out.append(CMFFrame(command: UInt16(buffer[i + 3]) | UInt16(buffer[i + 4]) << 8,
                                operation: buffer[i + 7], payload: payload))
            i = end + 2
        }
        while i < buffer.count, buffer[i] != 0x55 { i += 1 }
        buffer.removeFirst(i)
        return out
    }

    private static func le(_ v: UInt16) -> [UInt8] { [UInt8(v & 0xFF), UInt8(v >> 8)] }
}

@MainActor
final class CMFAdapter: QueuedBrandAdapter, BrandControls {
    override class var kind: AdapterKind { .cmf }
    override class var serviceUUID: String { "AEAC4A03-DFF5-498F-843A-34487CF133EB" }   // [NA]
    override class var label: String { "CMF" }

    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard ExperimentalAdapters.ownSwitchAllows(kind), id.isAudio,
              id.name.uppercased().contains("CMF BUDS PRO 2") else { return 0 }
        return id.serviceUUIDs.contains(serviceUUID) ? 60 : 55
    }

    /// Everything this adapter can send ([NA]).
    enum Command {
        static let readBattery: UInt16 = 0xC007
        static let readNoise: UInt16 = 0xC01E
        static let readPreset: UInt16 = 0xC050
        static let readFirmware: UInt16 = 0xC042
        static let setNoise: UInt16 = 0xF00F
        static let setPreset: UInt16 = 0xF01D
    }
    /// Sent by the earbuds on their own ([NA]).
    enum Event {
        static let battery: UInt16 = 0xE001
        static let noise: UInt16 = 0xE003
    }

    private var buffer: [UInt8] = []
    private(set) var noiseSelection: Int?
    func brandMode(_ id: Int) -> BrandMode? { [1: .anc, 2: .anc, 3: .anc, 4: .adaptive, 7: .ambient, 5: .off][id] }
    private(set) var presetSelection: Int?

    let noiseChoices = [BrandChoice(id: 1, title: L("Gürültü engelleme: yüksek")), BrandChoice(id: 2, title: L("Gürültü engelleme: orta")),
                        BrandChoice(id: 3, title: L("Gürültü engelleme: düşük")), BrandChoice(id: 4, title: L("Gürültü engelleme: uyarlanır")),
                        BrandChoice(id: 7, title: L("Ortam sesi")), BrandChoice(id: 5, title: L("Kapalı"))]
    /// 6 (Custom) is shown when active but not offered: its band table is only partly confirmed.
    let presetChoices = [BrandChoice(id: 0, title: "Dirac Opteo"), BrandChoice(id: 1, title: "Rock"),
                         BrandChoice(id: 2, title: "Electronic"), BrandChoice(id: 3, title: "Pop"),
                         BrandChoice(id: 4, title: "Enhance Vocals"), BrandChoice(id: 5, title: "Classical")]

    func selectNoise(_ id: Int) {
        guard noiseChoices.contains(where: { $0.id == id }) else { return }
        submit([request(Command.setNoise, [0x01, UInt8(id), 0x00]), request(Command.readNoise, [0x03])])
    }

    func selectPreset(_ id: Int) {
        guard presetChoices.contains(where: { $0.id == id }) else { return }
        submit([request(Command.setPreset, [UInt8(id), 0x00]), request(Command.readPreset)])
    }

    private func request(_ command: UInt16, _ payload: [UInt8] = []) -> Request {
        let id = nextID()
        return Request(id: id, bytes: CMFFrame(command: command, operation: id, payload: payload).bytes)
    }

    override func channelDidOpen() -> [[UInt8]] {
        buffer = []
        return enqueue([request(Command.readBattery), request(Command.readNoise, [0x03]),
                        request(Command.readPreset), request(Command.readFirmware)])
    }

    override func vendorRefresh() -> [[UInt8]] { inFlight == nil ? enqueue([request(Command.readBattery)]) : [] }

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        buffer += bytes
        var out: [[UInt8]] = []
        for frame in noted(CMFFrame.parseMany(&buffer), { $0.bytes }) {
            switch frame.command {
            case Event.battery: battery(frame.payload)
            case Event.noise: out += enqueue([request(Command.readNoise, [0x03])])   // its layout is not documented: ask
            default:
                // A reply is the request's command with the top bit cleared.
                guard answered(frame.operation) else { continue }
                reply(frame)
                out += next()
            }
        }
        return out
    }

    private func reply(_ frame: CMFFrame) {
        let p = frame.payload
        switch frame.command | 0x8000 {
        case Command.readBattery: battery(p)
        case Command.readNoise:
            guard p.count >= 5 else { return }
            noiseSelection = Int(p[4])
            log(String(format: L("gürültü modu %@"), noiseChoices.first { $0.id == Int(p[4]) }?.title ?? "\(p[4])"))
        case Command.readPreset:
            if let v = p.first { presetSelection = Int(v) }
        case Command.readFirmware:
            log("firmware " + (String(bytes: p.filter { (0x20..<0x7F).contains($0) }, encoding: .ascii) ?? "?"))
        default: break
        }
    }

    /// count, then (slot, level) pairs; slot 2 left, 3 right, 4 case; bit 7 of the level = charging.
    private func battery(_ p: [UInt8]) {
        guard let count = p.first, p.count >= 1 + Int(count) * 2 else { return }
        var b = BatteryLevels()
        for i in 0..<Int(count) {
            let level = Int(p[2 + i * 2] & 0x7F)
            guard level <= 100 else { continue }
            switch p[1 + i * 2] {
            case 2: b.left = level
            case 3: b.right = level
            case 4: b.caseLevel = level
            default: break
            }
        }
        if !b.isEmpty { reportBattery(b) }
    }

    override func sessionEnded() {
        super.sessionEnded()
        buffer = []
        noiseSelection = nil
        presetSelection = nil
    }
}

// MARK: - REDMI Buds 8 Pro

/// [RB] FE DC BA, flags, command, length (u16 BE), payload, EF. No checksum.
struct RedmiFrame: Equatable {
    var flags: UInt8
    var command: UInt8
    var payload: [UInt8]

    static let start: [UInt8] = [0xFE, 0xDC, 0xBA]
    static let headerLength = 7
    static let maxPayload = 1024   // our own sanity limit

    var bytes: [UInt8] {
        Self.start + [flags, command, UInt8(payload.count >> 8), UInt8(payload.count & 0xFF)] + payload + [0xEF]
    }

    static func parseMany(_ buffer: inout [UInt8]) -> [RedmiFrame] {
        var out: [RedmiFrame] = []
        var i = 0
        while buffer.count - i >= headerLength {
            let length = Int(buffer[i + 5]) << 8 | Int(buffer[i + 6])
            guard Array(buffer[i..<i + 3]) == start, length <= maxPayload else { i += 1; continue }
            let end = i + headerLength + length
            guard buffer.count > end else { break }
            guard buffer[end] == 0xEF else { i += 1; continue }
            out.append(RedmiFrame(flags: buffer[i + 3], command: buffer[i + 4], payload: Array(buffer[(i + headerLength)..<end])))
            i = end + 1
        }
        while i < buffer.count, buffer[i] != start[0] { i += 1 }
        buffer.removeFirst(i)
        return out
    }
}

/// Noise mode only: the battery is on the Fast Pair channel and the source gives no read command, so
/// macOS's battery stays and the mode is unknown until the earbuds report it.
@MainActor
final class RedmiAdapter: QueuedBrandAdapter, BrandControls {
    override class var kind: AdapterKind { .redmi }
    override class var serviceUUID: String { "0000FD2D-0000-1000-8000-00805F9B34FB" }   // [RB]
    override class var label: String { "REDMI" }

    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard ExperimentalAdapters.ownSwitchAllows(kind), id.isAudio,
              id.name.uppercased().contains("REDMI BUDS 8 PRO") else { return 0 }
        return id.serviceUUIDs.contains(serviceUUID) ? 60 : 55
    }

    private var buffer: [UInt8] = []
    private var requested: [UInt8: Int] = [:]
    private(set) var noiseSelection: Int?
    func brandMode(_ id: Int) -> BrandMode? { [1: .anc, 2: .ambient, 0: .off][id] }

    let noiseChoices = [BrandChoice(id: 1, title: L("Gürültü engelleme")), BrandChoice(id: 2, title: L("Ortam sesi")),
                        BrandChoice(id: 0, title: L("Kapalı"))]
    /// Second byte of each mode as observed; its meaning is unknown ([RB]).
    private static let observed: [Int: UInt8] = [0: 0x13, 1: 0x13, 2: 0x01]

    func selectNoise(_ id: Int) {
        guard channelOpen, let extra = Self.observed[id] else { return }
        let seq = nextID()
        requested[seq] = id
        submit([Request(id: seq, bytes: RedmiFrame(flags: 0xC0, command: 0xF2,
                                                   payload: [seq, 0x04, 0x00, 0x0B, UInt8(id), extra]).bytes)])
    }

    override func channelDidOpen() -> [[UInt8]] { buffer = []; return [] }

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        buffer += bytes
        var out: [[UInt8]] = []
        for frame in noted(RedmiFrame.parseMany(&buffer), { $0.bytes }) {
            let p = frame.payload
            switch frame.command {
            case 0xF2:   // status, sequence
                guard p.count == 2, answered(p[1]) else { continue }
                let mode = requested.removeValue(forKey: p[1])
                if p[0] == 0, let mode { report(mode) } else {
                    logFailure("PROTOCOL_ERROR(\(p[0]))", L("kulaklık komutu kabul etmedi"))
                }
                out += next()
            case 0xF4 where p.count >= 5 && Array(p[1...3]) == [0x04, 0x00, 0x0B]: report(Int(p[4]))
            case 0x0E where p.count >= 4 && Array(p[1...2]) == [0x02, 0x04]: report(Int(p[3]))
            default: break
            }
        }
        return out
    }

    private func report(_ mode: Int) {
        guard let choice = noiseChoices.first(where: { $0.id == mode }) else { return }
        noiseSelection = mode
        log(String(format: L("gürültü modu %@"), choice.title))
    }

    override func sessionEnded() {
        super.sessionEnded()
        buffer = []
        requested = [:]
        noiseSelection = nil
    }
}
