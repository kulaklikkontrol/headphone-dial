// Source:  [JC] jbl-ctl, rev 0927c9f, README + jbl.py, MIT licence, read 25.11.2026. Summarised in
//          docs/protocols/jbl.md (rows quoted as [JC] below). Only protocol facts were taken
//          (transport, service UUID, frame layout, command numbers); no code was copied.
// Scope:   JBL LIVE 770NC only (the one model the source tested, with captures of its own headset).
//          jbl.py was read again on 23.12.2026: battery, noise control, EQ presets and four switches.
// Status:  EXPERIMENTAL - not tested on real JBL headphones. Off by default. Only the commands in
//          `Command` are sent; the ones that restart or reconnect the headset (0x81, 0x34) are left out.
@preconcurrency import CoreBluetooth
import Foundation

/// One JBL control frame: AA, command (1), length (1), data. EQ frames that carry a preset have a
/// two byte little-endian length ([JC] eq_frame, payload); the EQ read request has the short form.
struct JBLFrame: Equatable {
    var command: UInt8
    var data: [UInt8] = []

    static let start: UInt8 = 0xAA                // [JC] Çerçeve
    static let headerLength = 3

    enum Command {
        static let acknowledge: UInt8 = 0x00      // data: command, 00
        static let battery: UInt8 = 0x25
        static let noiseControl: UInt8 = 0x91     // [JC] ANC / ortam
        static let voicePrompts: UInt8 = 0x93
        static let spatialSound: UInt8 = 0x9D
        static let quietEqualizer: UInt8 = 0x9E
        static let equalizer: UInt8 = 0xA2        // [JC] EQ
        static let volumeLimit: UInt8 = 0xA5
        static let rejected: UInt8 = 0xEE         // data: command
    }

    /// Nil when the data does not fit the one length byte.
    var bytes: [UInt8]? {
        guard data.count <= 0xFF else { return nil }
        return [Self.start, command, UInt8(data.count)] + data
    }

    /// The form with the two byte length.
    var longBytes: [UInt8] { [Self.start, command, UInt8(data.count & 0xFF), UInt8(data.count >> 8 & 0xFF)] + data }

    /// The frame as the headphones send it.
    var receivedBytes: [UInt8]? { command == Command.equalizer ? longBytes : bytes }

    /// Takes every complete frame off the front of `buffer`, skipping bytes until the next AA.
    static func parseMany(_ buffer: inout [UInt8]) -> [JBLFrame] {
        var out: [JBLFrame] = []
        var i = 0
        while buffer.count - i >= headerLength {
            guard buffer[i] == start else { i += 1; continue }
            let long = buffer[i + 1] == Command.equalizer
            guard !long || buffer.count - i > headerLength else { break }
            let length = Int(buffer[i + 2]) | (long ? Int(buffer[i + 3]) << 8 : 0)
            let s = i + headerLength + (long ? 1 : 0)
            guard length <= 1024 else { i += 1; continue }   // our own sanity limit
            guard buffer.count >= s + length else { break }
            out.append(JBLFrame(command: buffer[i + 1], data: Array(buffer[s..<s + length])))
            i = s + length
        }
        while i < buffer.count, buffer[i] != start { i += 1 }
        buffer.removeFirst(i)
        return out
    }
}

/// Noise control ([JC] 0x91): the state is 12 followed by pairs 01 ANC, 02 Ambient Aware, 03 TalkThru.
enum JBLNoiseMode: UInt8, Equatable {
    case off = 0x00, anc = 0x01, ambient = 0x02, talkThru = 0x03

    init?(frame: JBLFrame) {
        let d = frame.data
        guard frame.command == JBLFrame.Command.noiseControl, d.count >= 7, d[0] == 0x12 else { return nil }
        var active: [JBLNoiseMode] = []
        for i in stride(from: 1, to: d.count - 1, by: 2) where d[i + 1] == 1 {
            guard d[i] != 0, let mode = JBLNoiseMode(rawValue: d[i]) else { continue }
            active.append(mode)
        }
        guard active.count <= 1 else { return nil }
        self = active.first ?? .off
    }
}

/// [JC] EQ_PRESETS: id, gains in dB for 32 Hz ... 16 kHz.
struct JBLPreset: Equatable {
    var id: UInt8
    var title: String
    var gains: [Float]

    static let frequencies: [Float] = [32, 64, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
    static let all = [
        JBLPreset(id: 0x00, title: L("Kapalı"), gains: Array(repeating: 0, count: 10)),
        JBLPreset(id: 0x01, title: "Jazz", gains: [4, 3, 1, 2.5, -1.5, -1.5, 0, 1, 3, 4]),
        JBLPreset(id: 0x02, title: "Vocal", gains: [-1.5, -3, -3, 1, 3.5, 3.5, 3, 1.5, 0, -1.5]),
        JBLPreset(id: 0x03, title: "Bass", gains: [4, 4, 3, 2.5, 0.5, 0, 0, 0, 0, 0]),
        JBLPreset(id: 0x06, title: "Club", gains: [2, 1.5, 1, 0, 0, 0, 0, 1, 1, 2]),
        JBLPreset(id: 0x07, title: "Studio", gains: [-2, -1, -1, -0.5, 0, 0, 0, 0, 0, 0]),
        JBLPreset(id: 0x09, title: "Extreme Bass", gains: [4, 4.5, 4.5, 3.5, -1, 0, 0, 2, 2, 0]),
    ]

    var bytes: [UInt8] {
        var data: [UInt8] = [0x03, id, 0, 0, 0, 0, 0x30] + Array(repeating: 0, count: 8)
        for (gain, frequency) in zip(gains, Self.frequencies) {
            data += [0x0A, 0x01]
            for v in [gain, frequency] { withUnsafeBytes(of: v.bitPattern.littleEndian) { data += $0 } }
        }
        return JBLFrame(command: JBLFrame.Command.equalizer, data: data + [0x0A]).longBytes
    }
}

/// JBL LIVE 770NC: the generic adapter plus the LE control service (no RFCOMM channel).
@MainActor
final class JBLAdapter: LEBrandAdapter, BrandControls {
    override class var kind: AdapterKind { .jbl }
    override class var serviceUUID: String { "65786365-6C70-6F69-6E74-2E636F6D0000" }   // [JC] Taşıma (BLE GATT)
    override class var label: String { "JBL" }

    /// The service is an LE one, so it is never in the classic SDP list; the name decides.
    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard ExperimentalAdapters.ownSwitchAllows(kind), id.isAudio,   // own switch: HuaweiAdapter.swift
              id.squashedName.contains("LIVE770NC") else { return 0 }
        return id.serviceUUIDs.contains(serviceUUID) ? 60 : 55
    }

    override class var leProfile: LEControlProfile {
        LEControlProfile(service: CBUUID(string: serviceUUID),
                         write: CBUUID(string: "65786365-6C70-6F69-6E74-2E636F6D0002"))   // [JC] WRITE
    }

    private var buffer: [UInt8] = []
    private(set) var noiseMode: JBLNoiseMode?
    private(set) var ignoredFrames = 0

    // MARK: Frames

    typealias Command = JBLFrame.Command

    /// Read requests ([JC] getters). The EQ one keeps the short length in the source.
    static let reads: [JBLFrame] = [
        JBLFrame(command: Command.battery, data: [0x00]), JBLFrame(command: Command.noiseControl, data: [0x11]),
        JBLFrame(command: Command.equalizer, data: [0x01, 0xFF]), JBLFrame(command: Command.spatialSound, data: [0x01]),
        JBLFrame(command: Command.quietEqualizer, data: [0x01]), JBLFrame(command: Command.volumeLimit, data: [0x01]),
        JBLFrame(command: Command.voicePrompts, data: [0x04]),
    ]

    override func channelDidOpen() -> [[UInt8]] {
        buffer = []
        reset()
        return Self.reads.compactMap(\.bytes)
    }

    override func vendorRefresh() -> [[UInt8]] { [Self.reads[0]].compactMap(\.bytes) }

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        guard channelOpen else { return [] }
        buffer += bytes
        var out: [[UInt8]] = []
        for frame in noted(JBLFrame.parseMany(&buffer), { $0.receivedBytes }) {
            let d = frame.data
            switch frame.command {
            case Command.noiseControl:
                guard let mode = JBLNoiseMode(frame: frame) else { ignoredFrames += 1; continue }
                noiseMode = mode
                log(String(format: L("gürültü modu %@"), Self.name(mode)))
            case Command.battery where d.count >= 4 && d[3] <= 100:
                var b = BatteryLevels()
                b.main = Int(d[3])
                reportBattery(b)
            case Command.equalizer where d.count >= 2 && d[0] == 0x04: presetSelection = Int(d[1])
            case Command.spatialSound where d.count >= 3:
                spatialMode = d[2]
                values[Command.spatialSound] = d[1] == 1
            case Command.quietEqualizer where d.count >= 2: values[Command.quietEqualizer] = d[1] == 1
            case Command.volumeLimit where d.count >= 3: values[Command.volumeLimit] = d[2] == 1
            case Command.voicePrompts where d.count >= 2 && d[0] == 0x05: values[Command.voicePrompts] = d[1] == 1
            case Command.acknowledge where !d.isEmpty:
                // A write was taken: ask for the value, so that only reported values are shown.
                out += Self.reads.filter { $0.command == d[0] }.compactMap(\.bytes)
            case Command.rejected where !d.isEmpty:
                logFailure(String(format: "PROTOCOL_ERROR(%02X)", d[0]), L("kulaklık komutu kabul etmedi"))
            default: ignoredFrames += 1
            }
        }
        return out
    }

    override func sessionEnded() {
        super.sessionEnded()
        buffer = []
        reset()
    }

    private func reset() {
        noiseMode = nil
        presetSelection = nil
        spatialMode = 1
        values = [:]
    }

    private func submit(_ bytes: [UInt8]?) {
        if let bytes { submit([Request(id: 0, bytes: bytes, expectsReply: false)]) }
    }

    // MARK: Controls

    private(set) var presetSelection: Int?
    private var spatialMode: UInt8 = 1
    private var values: [UInt8: Bool] = [:]

    let noiseChoices = [JBLNoiseMode.anc, .ambient, .talkThru, .off].map { BrandChoice(id: Int($0.rawValue), title: JBLAdapter.name($0)) }
    let presetChoices = JBLPreset.all.map { BrandChoice(id: Int($0.id), title: $0.title) }
    var noiseSelection: Int? { noiseMode.map { Int($0.rawValue) } }
    func brandMode(_ id: Int) -> BrandMode? {
        switch JBLNoiseMode(rawValue: UInt8(clamping: id)) {
        case .anc?: return .anc
        case .ambient?: return .ambient
        case .talkThru?: return .extra("TalkThru")
        case .off?: return .off
        case nil: return nil
        }
    }

    /// Only the settings the headphones answered for.
    var switches: [BrandSwitch] {
        [(Command.spatialSound, L("Uzamsal ses")), (Command.quietEqualizer, L("Düşük seste dinamik EQ")),
         (Command.volumeLimit, L("Ses sınırlayıcı")), (Command.voicePrompts, L("Sesli uyarılar"))].compactMap { command, title in
            values[command].map { BrandSwitch(id: Int(command), title: title, isOn: $0) }
        }
    }

    func selectNoise(_ id: Int) {
        guard let mode = UInt8(exactly: id).flatMap(JBLNoiseMode.init(rawValue:)) else { return }
        submit(Self.setNoiseMode(mode).bytes)
    }

    func selectPreset(_ id: Int) { submit(JBLPreset.all.first { Int($0.id) == id }?.bytes) }

    func setSwitch(_ id: Int, _ on: Bool) {
        guard let command = UInt8(exactly: id), values[command] != nil else { return }
        let v: UInt8 = on ? 1 : 0
        let data: [UInt8]
        switch command {
        case Command.spatialSound: data = [0x00, v, spatialMode == 0 ? 1 : spatialMode]
        case Command.quietEqualizer: data = [0x00, v]
        case Command.volumeLimit: data = [0x00, 0x01, v]
        case Command.voicePrompts: data = [0x03, v]
        default: return
        }
        submit(JBLFrame(command: command, data: data).bytes)
    }

    static func setNoiseMode(_ mode: JBLNoiseMode) -> JBLFrame {   // [JC] 0x91: 10 + pairs, 13 = all off
        let data: [UInt8] = mode == .off ? [0x13]
            : [0x10] + [JBLNoiseMode.anc, .ambient, .talkThru].flatMap { [$0.rawValue, $0 == mode ? 1 : 0] }
        return JBLFrame(command: JBLFrame.Command.noiseControl, data: data)
    }

    static func name(_ m: JBLNoiseMode) -> String {
        switch m {
        case .off: return L("Kapalı")
        case .anc: return "ANC"
        case .ambient: return "Ambient Aware"
        case .talkThru: return "TalkThru"
        }
    }
}
