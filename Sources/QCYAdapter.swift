// Source:  [Q] allansomensi/qcyx, rev e3094f3, MIT, docs/protocol, read 2026-12-23: "Strictly black-box:
//          BLE traffic observation only, never disassembling QCY software." Summarised in
//          docs/protocols/qcy.md. Only values the source marks as confirmed were taken; no code was copied.
// Scope:   QCY MeloBuds Pro (HT08) only. The source warns that other QCY models differ, and that
//          transparency can switch the AilyBuds Pro off: no other QCY model may match here.
// Status:  EXPERIMENTAL - not tested on our own hardware. Off by default, own switch. Never sent: reset,
//          factory reset, rename, firmware transfer. Left out: EQ (no read back) and sleep mode (unclear value).
@preconcurrency import CoreBluetooth
import Foundation

/// FF, body length, then blocks of command, length, parameters. No checksum. One LE value is one frame.
struct QCYFrame: Equatable {
    struct Block: Equatable {
        var command: UInt8
        var parameters: [UInt8] = []
    }

    var blocks: [Block]

    var bytes: [UInt8] {
        let body = blocks.flatMap { [$0.command, UInt8($0.parameters.count)] + $0.parameters }
        return [0xFF, UInt8(body.count)] + body
    }

    init(blocks: [Block]) { self.blocks = blocks }
    init(_ command: UInt8, _ parameters: [UInt8]) { blocks = [Block(command: command, parameters: parameters)] }

    /// nil for anything that is not exactly one well-formed frame.
    init?(parsing b: [UInt8]) {
        guard b.count >= 4, b[0] == 0xFF, Int(b[1]) == b.count - 2 else { return nil }
        var found: [Block] = []
        var i = 2
        while i < b.count {
            guard i + 1 < b.count, i + 2 + Int(b[i + 1]) <= b.count else { return nil }
            let end = i + 2 + Int(b[i + 1])
            found.append(Block(command: b[i], parameters: Array(b[(i + 2)..<end])))
            i = end
        }
        blocks = found
    }
}

@MainActor
final class QCYAdapter: LEBrandAdapter, BrandControls {
    override class var kind: AdapterKind { .qcy }
    override class var serviceUUID: String { "0000A001-0000-1000-8000-00805F9B34FB" }   // [Q]
    override class var label: String { "QCY" }
    /// The adaptive mode took up to 6.5 s to be confirmed; the source waits 10 s.
    override class var responseTimeout: TimeInterval { 10 }

    /// The advertisement carries company 0x521C, not the service. 0x1002 answers, and a plain read of it
    /// gives the current settings; 0x0008 is the battery.
    override class var leProfile: LEControlProfile {
        LEControlProfile(service: CBUUID(string: "A001"), write: CBUUID(string: "1001"), notify: CBUUID(string: "1002"),
                         readOnOpen: [CBUUID(string: "0008"), CBUUID(string: "1002")], advertisedCompany: 0x521C)
    }

    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard ExperimentalAdapters.ownSwitchAllows(kind), id.isAudio,
              id.squashedName.contains("MELOBUDSPRO"), !id.squashedName.contains("PRO+") else { return 0 }
        return 55
    }

    enum Command {
        static let gameMode: UInt8 = 0x09
        static let noise: UInt8 = 0x17
        static let noiseResult: UInt8 = 0x28
        static let wearDetection: UInt8 = 0x2C
        static let query: UInt8 = 0xFE
    }

    /// The three scene bytes as one number.
    nonisolated static func sceneID(_ a: UInt8, _ b: UInt8, _ c: UInt8) -> Int { Int(a) << 16 | Int(b) << 8 | Int(c) }

    let noiseChoices: [BrandChoice] = {
        func levels(_ sub: UInt8, _ title: String) -> [BrandChoice] {
            (UInt8(0)...2).map { BrandChoice(id: QCYAdapter.sceneID(1, sub, $0), title: "\(title) · \($0 + 1)") }
        }
        return [BrandChoice(id: QCYAdapter.sceneID(1, 5, 0), title: L("Gürültü engelleme: uyarlanır"))]
            + levels(1, L("Gürültü engelleme: iç mekân")) + levels(2, L("Gürültü engelleme: günlük yol")) + levels(3, L("Gürültü engelleme: gürültülü ortam"))
            + [BrandChoice(id: QCYAdapter.sceneID(1, 4, 0), title: L("Gürültü engelleme: rüzgâr")),
               BrandChoice(id: QCYAdapter.sceneID(3, 2, 0), title: L("Ortam sesi: konuşma"))]
            + (UInt8(1)...6).map { BrandChoice(id: QCYAdapter.sceneID(3, 1, $0), title: "\(L("Ortam sesi")) · \($0)") }
            + [BrandChoice(id: QCYAdapter.sceneID(2, 0, 0), title: "Normal")]
    }()
    private(set) var noiseSelection: Int?
    func brandMode(_ id: Int) -> BrandMode? {
        if id == Self.sceneID(1, 5, 0) { return .adaptive }
        return [1: .anc, 2: .off, 3: .ambient][id >> 16]
    }
    /// Echoed by the earbuds, not confirmed as applied yet.
    private var echoed: Int?
    /// Wear detection and its "restore ANC" part, which is written together with it and kept as it is.
    private var wear: (on: Bool, restoreANC: UInt8)?
    private var gameMode: Bool?

    var switches: [BrandSwitch] {
        [(Command.wearDetection, L("Takma algılama"), wear?.on), (Command.gameMode, L("Oyun modu"), gameMode)].compactMap { id, title, value in
            value.map { BrandSwitch(id: Int(id), title: title, isOn: $0) }
        }
    }

    func selectNoise(_ id: Int) {
        guard noiseChoices.contains(where: { $0.id == id }) else { return }
        submit([Request(id: Command.noise, bytes: QCYFrame(Command.noise, [UInt8(id >> 16), UInt8(id >> 8 & 0xFF), UInt8(id & 0xFF)]).bytes)])
    }

    func setSwitch(_ id: Int, _ on: Bool) {
        let write: QCYFrame
        switch UInt8(exactly: id) {
        case Command.wearDetection:
            guard let wear else { return }
            write = QCYFrame(Command.wearDetection, [on ? 1 : 0, 0x01, wear.restoreANC])
        case Command.gameMode where gameMode != nil: write = QCYFrame(Command.gameMode, [on ? 1 : 2])
        default: return
        }
        let command = UInt8(id)
        // An answer to the write is not guaranteed, so the value is asked for afterwards.
        submit([Request(id: command, bytes: write.bytes, expectsReply: false),
                Request(id: command, bytes: QCYFrame(Command.query, [command]).bytes)])
    }

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        guard channelOpen else { return [] }
        // The battery characteristic has no frame; its first byte can never be FF (level 127 does not exist).
        if bytes.count == 3, bytes[0] != 0xFF { battery(bytes); return [] }
        guard let frame = QCYFrame(parsing: bytes) else { return [] }
        _ = noted([frame], { $0.bytes })
        var out: [[UInt8]] = []
        for block in frame.blocks {
            let p = block.parameters
            switch block.command {
            case Command.noise where p.count == 3:
                let scene = Self.sceneID(p[0], p[1], p[2])
                if inFlight?.id == Command.noise {
                    echoed = scene
                    replyReceived()   // it is alive; the confirmation has its own time
                    awaitReply()
                } else { report(scene) }
            case Command.noiseResult:
                guard answered(Command.noise) else { continue }
                if p == [0x01], let echoed { report(echoed) } else if p != [0x01] {
                    logFailure("PROTOCOL_ERROR(\(p.first.map(String.init) ?? "-"))", L("kulaklık komutu kabul etmedi"))
                }
                echoed = nil
                out += next()
            case Command.wearDetection:
                if p.count >= 3 { wear = (p[0] != 0, p[2]) }
                if answered(block.command) { out += next() }
            case Command.gameMode:
                if let v = p.first, v == 1 || v == 2 { gameMode = v == 1 }
                if answered(block.command) { out += next() }
            default: break
            }
        }
        return out
    }

    override func requestTimedOut() -> [[UInt8]] { echoed = nil; return super.requestTimedOut() }

    private func report(_ scene: Int) {
        noiseSelection = scene
        log(String(format: L("gürültü modu %@"), noiseChoices.first { $0.id == scene }?.title ?? String(format: "%06X", scene)))
    }

    /// left, right, case: bit 7 charging, then percent. This model always sends 0 for the case.
    private func battery(_ v: [UInt8]) {
        func level(_ b: UInt8) -> Int? { (1...100).contains(b & 0x7F) ? Int(b & 0x7F) : nil }
        let b = BatteryLevels(left: level(v[0]), right: level(v[1]), caseLevel: level(v[2]))
        if !b.isEmpty { reportBattery(b) }
    }

    override func sessionEnded() {
        super.sessionEnded()
        noiseSelection = nil
        echoed = nil
        wear = nil
        gameMode = nil
    }
}
