// Source:  Google Fast Pair specification, Message Stream and its extensions
//          https://developers.google.com/nearby/fast-pair/specifications/extensions/messagestream
//          https://developers.google.com/nearby/fast-pair/specifications/extensions/deviceinformation
//          https://developers.google.com/nearby/fast-pair/specifications/extensions/hearablecontrols
//          (pages last updated 2025-08-12, read 2026-11-19)
// Licence: page text CC BY 4.0, code samples Apache-2.0 (Google Developers site policy).
//          Official vendor documentation. Written from the specification text only; no code from any other project.
//          https://developers.google.com/nearby/fast-pair/specifications/extensions/sass
//          (Table 4.3 "Audio switch messages", read 2026-11-25; summarised in docs/protocols/fastpair.md)
// Status:  EXPERIMENTAL - not tested on any real Fast Pair headphones. Read-only: battery, model ID,
//          firmware, remaining time and the ANC state are read, plus the two SASS queries that carry
//          no MAC (get capability 0x10 → 0x11, get switching preference 0x21 → 0x22). Nothing is ever
//          written to the device: Set ANC and every SASS message from the Mac that carries data need an
//          account-key MAC this app does not have, so they are never sent. The connection status query
//          (0x33) needs no MAC but its answer is encrypted with the account key, so it is not sent either.
//          Since 1.6: each read waits for its reply for `timeout` seconds (the SASS page allows one
//          second for 0x10 → 0x11; we wait longer for slow links); no reply or a NAK naming the read marks
//          it unsupported and it is not asked again on this connection. A timer runs the time-out even
//          when the link stays silent and is cancelled when the channel closes. A read only counts as
//          answered by a reply that parses; a valid reply that comes after the time-out is still used and
//          clears the unsupported mark. Sony headphones stay with the
//          Sony driver while that driver is on.
import Foundation
import SwiftUI

/// One Message Stream frame: group (1 byte), code (1 byte), data length (2 bytes, big-endian), data.
struct FastPairMessage: Equatable {
    var group: UInt8
    var code: UInt8
    var data: [UInt8] = []

    enum Group {
        static let deviceInformation: UInt8 = 0x03
        static let sass: UInt8 = 0x07
        static let hearableControl: UInt8 = 0x08
        static let acknowledgement: UInt8 = 0xFF
    }
    /// Smart Audio Source Switching (group 0x07): only the MAC-free reads are listed.
    enum SASS {
        static let getCapability: UInt8 = 0x10
        static let notifyCapability: UInt8 = 0x11
        static let getSwitchingPreference: UInt8 = 0x21
        static let notifySwitchingPreference: UInt8 = 0x22
        /// Codes that need the account key (MAC) or return data encrypted with it. Never sent.
        static let needsAccountKey: Set<UInt8> = [0x11, 0x12, 0x20, 0x30, 0x31, 0x33, 0x40, 0x41, 0x42, 0x43]
    }
    enum DeviceInformation {
        static let modelID: UInt8 = 0x01
        static let bleAddress: UInt8 = 0x02
        static let battery: UInt8 = 0x03
        static let remainingTime: UInt8 = 0x04
        static let firmware: UInt8 = 0x09
    }
    enum HearableControl {
        static let getANC: UInt8 = 0x11
        static let notifyANC: UInt8 = 0x13
    }
    /// Every frame this app may send: data-less reads that need no account key.
    static let allowedRequests: [FastPairMessage] = [
        FastPairMessage(group: Group.hearableControl, code: HearableControl.getANC),
        FastPairMessage(group: Group.sass, code: SASS.getCapability),
        FastPairMessage(group: Group.sass, code: SASS.getSwitchingPreference)
    ]

    enum Acknowledgement {
        static let ack: UInt8 = 0x01
        static let nak: UInt8 = 0x02
    }

    static let headerLength = 4
    /// Longest data the parser waits for. The longest message read here is the firmware string; the
    /// stream has no start byte, so a bigger length means the stream is out of step and is dropped.
    static let maxData = 512

    /// The message that answers one of `allowedRequests`.
    static func reply(to request: FastPairMessage) -> (group: UInt8, code: UInt8)? {
        switch (request.group, request.code) {
        case (Group.hearableControl, HearableControl.getANC): return (Group.hearableControl, HearableControl.notifyANC)
        case (Group.sass, SASS.getCapability): return (Group.sass, SASS.notifyCapability)
        case (Group.sass, SASS.getSwitchingPreference): return (Group.sass, SASS.notifySwitchingPreference)
        default: return nil
        }
    }

    var bytes: [UInt8] {
        [group, code, UInt8(data.count >> 8), UInt8(data.count & 0xFF)] + data
    }

    /// Takes every complete frame off the front of `buffer`; a partial frame stays for the next read.
    /// A length over `maxData` cannot be resynchronised (no start byte), so the whole buffer is dropped.
    static func parseMany(_ buffer: inout [UInt8]) -> [FastPairMessage] {
        var out: [FastPairMessage] = []
        var i = 0
        while buffer.count - i >= headerLength {
            let length = Int(buffer[i + 2]) << 8 | Int(buffer[i + 3])
            guard length <= maxData else { buffer.removeAll(); return out }
            guard buffer.count - i - headerLength >= length else { break }
            let start = i + headerLength
            out.append(FastPairMessage(group: buffer[i], code: buffer[i + 1], data: Array(buffer[start..<start + length])))
            i = start + length
        }
        buffer.removeFirst(i)
        return out
    }
}

/// One battery byte: bit 7 = charging, bits 0-6 = percent, 0x7F = unknown.
struct FastPairBattery: Equatable {
    var level: Int?
    var charging: Bool

    init(level: Int?, charging: Bool) {
        self.level = level
        self.charging = charging
    }

    init(byte: UInt8) {
        let value = Int(byte & 0x7F)
        level = value == 0x7F || value > 100 ? nil : value
        charging = byte & 0x80 != 0
    }

    /// "Battery updated" data: left bud (or the headset), right bud, case.
    static func levels(_ data: [UInt8]) -> (left: FastPairBattery, right: FastPairBattery, case: FastPairBattery)? {
        guard data.count >= 3 else { return nil }
        return (FastPairBattery(byte: data[0]), FastPairBattery(byte: data[1]), FastPairBattery(byte: data[2]))
    }
}

/// "Notify ANC state" data, exactly 4 bytes: version, UI toggles, settable toggles, current state.
/// Anything the spec rules out is rejected rather than half-read: a reserved or undefined flag bit,
/// a settable mode that is not shown in the UI, or a current state that is not exactly one shown mode
/// ("only one bit can be set and value of this byte shall be non zero").
struct FastPairANCState: Equatable {
    enum Mode: String, CaseIterable {
        case transparent, adaptive, off, anc

        /// Flag bit, most significant first: bit 0 transparent, 1 adaptive, 2 off, 3 reserved, 4 ANC.
        var bit: UInt8 {
            switch self {
            case .transparent: return 0x80
            case .adaptive: return 0x40
            case .off: return 0x20
            case .anc: return 0x08
            }
        }

        var title: String {
            switch self {
            case .transparent: return L("Şeffaf mod")
            case .adaptive: return L("Uyarlanabilir gürültü engelleme")
            case .off: return L("Kapalı")
            case .anc: return L("Gürültü engelleme")
            }
        }

        static let allBits: UInt8 = allCases.reduce(0) { $0 | $1.bit }

        /// nil if a bit outside the four modes is set (bit 3 is reserved, bits 5-7 are not defined).
        static func modes(_ flags: UInt8) -> Set<Mode>? {
            guard flags & ~allBits == 0 else { return nil }
            return Set(allCases.filter { flags & $0.bit != 0 })
        }
    }

    var version: UInt8
    var available: Set<Mode>
    var settable: Set<Mode>
    var current: Mode

    init?(data: [UInt8]) {
        guard data.count == 4,
              let available = Mode.modes(data[1]),
              let settable = Mode.modes(data[2]), settable.isSubset(of: available),
              let current = Mode.allCases.first(where: { $0.bit == data[3] }), available.contains(current)
        else { return nil }
        version = data[0]
        self.available = available
        self.settable = settable
        self.current = current
    }
}

/// Headphones that offer Google's Fast Pair Message Stream over RFCOMM.
@MainActor
final class FastPairAdapter: VendorLayerAdapter {
    override class var kind: AdapterKind { .fastPair }
    override class var serviceUUID: String { "DF21FE2C-2515-4FDB-8886-F12C4D67927C" }
    override class var label: String { "Fast Pair" }

    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard id.isAudio, id.serviceUUIDs.contains(serviceUUID) else { return 0 }
        // Sony headphones also offer Fast Pair; the Sony driver keeps them while it is on.
        if AdapterRegistry.sonyEnabled && SonyControlService.match(id) > 0 { return 0 }
        return 50
    }

    /// Seconds a read waits for its reply before it counts as unsupported.
    static let timeout: TimeInterval = 3
    var now: () -> Date = Date.init

    private var buffer: [UInt8] = []
    private(set) var modelID: String?
    private(set) var firmware: String?
    private(set) var remainingMinutes: Int?
    private(set) var anc: FastPairANCState?
    private(set) var battery: (left: FastPairBattery, right: FastPairBattery, case: FastPairBattery)?
    /// SASS replies kept as raw hex (layout not interpreted): 0x11 capability, 0x22 switching preference.
    private(set) var sassCapability: String?
    private(set) var sassSwitchingPreference: String?
    /// Reads sent on this connection and still waiting for their reply.
    private var pending: [(request: FastPairMessage, sentAt: Date)] = []
    /// Reads the headphones did not answer (time-out) or refused (NAK), as "group code" hex.
    private(set) var unsupported: Set<String> = []

    override func channelDidOpen() -> [[UInt8]] {
        buffer = []
        unsupported = []
        // The headphones send model ID, battery… on their own; the ANC state and SASS only when asked.
        let sentAt = now()
        pending = FastPairMessage.allowedRequests.map { ($0, sentAt) }
        rearm()
        return FastPairMessage.allowedRequests.map(\.bytes)
    }

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        buffer += bytes
        let before = buffer.count
        let messages = noted(FastPairMessage.parseMany(&buffer), { $0.bytes })
        if buffer.isEmpty, messages.isEmpty, before > FastPairMessage.headerLength {
            logFailure("PARSE", String(format: L("geçersiz uzunluk, %d bayt atıldı"), before))
        }
        for message in messages { handle(message) }
        expire()
        rearm()
        return []
    }

    override func vendorRefresh() -> [[UInt8]] {
        expire()
        rearm()
        return []   // read-only: a refresh only checks for reads that never got an answer
    }

    /// Model ID and firmware stay: they belong to the headphones, not to the connection.
    override func vendorChannelEnded() {
        battery = nil
        remainingMinutes = nil
        anc = nil
        withdrawBattery()
    }

    /// A read ran out of time while the link stayed silent.
    override func vendorTimerFired() -> [[UInt8]] {
        expire()
        rearm()
        return []
    }

    /// Sets the timer for the earliest read still waiting, or cancels it when nothing waits.
    private func rearm() {
        guard channelOpen, let first = pending.map(\.sentAt).min() else { return disarmTimer() }
        armTimer(after: first.addingTimeInterval(Self.timeout).timeIntervalSince(now()))
    }

    private static func name(_ group: UInt8, _ code: UInt8) -> String { hex([group, code]) }

    /// A reply that parsed: its read is done, and a read given up on (time-out or NAK) is supported after all.
    private func answered(_ group: UInt8, _ code: UInt8) {
        guard let request = FastPairMessage.allowedRequests.first(where: {
            FastPairMessage.reply(to: $0).map { $0 == (group, code) } ?? false
        }) else { return }
        pending.removeAll { $0.request == request }
        let name = Self.name(request.group, request.code)
        if unsupported.remove(name) != nil {
            log(String(format: L("%@ geç yanıt verdi, yanıtsız işareti kaldırıldı"), name))
        }
    }

    private func expire() {
        let late = pending.filter { now().timeIntervalSince($0.sentAt) >= Self.timeout }
        guard !late.isEmpty else { return }
        pending.removeAll { p in late.contains { $0.request == p.request } }
        for p in late {
            let name = Self.name(p.request.group, p.request.code)
            unsupported.insert(name)
            logFailure("TIMEOUT", String(format: L("%@ yanıtsız kaldı (zaman aşımı), desteklenmiyor sayıldı"), name))
        }
    }

    private func handle(_ m: FastPairMessage) {
        typealias G = FastPairMessage.Group
        typealias D = FastPairMessage.DeviceInformation
        switch (m.group, m.code) {
        case (G.deviceInformation, D.modelID):
            modelID = Self.hex(m.data).replacingOccurrences(of: " ", with: "")
            log("model ID \(modelID ?? "?")")
        case (G.deviceInformation, D.battery):
            guard let b = FastPairBattery.levels(m.data) else { return }
            battery = b
            // A headset reports itself in the first byte and "unknown" for the rest.
            let single = b.right.level == nil && b.case.level == nil
            reportBattery(single ? BatteryLevels(main: b.left.level)
                                 : BatteryLevels(left: b.left.level, right: b.right.level, caseLevel: b.case.level))
        case (G.deviceInformation, D.remainingTime):
            guard !m.data.isEmpty, m.data.count <= 2 else { return }
            remainingMinutes = m.data.reduce(0) { $0 << 8 | Int($1) }
            log(String(format: L("kalan süre %@ dk"), String(remainingMinutes ?? 0)))
        case (G.deviceInformation, D.firmware):
            firmware = String(decoding: m.data, as: UTF8.self)
            log(String(format: L("yazılım %@"), firmware ?? "?"))
        case (G.hearableControl, FastPairMessage.HearableControl.notifyANC):
            // A reply that does not parse leaves the read waiting (and to time out if nothing better comes).
            guard let state = FastPairANCState(data: m.data) else {
                return log(String(format: L("geçersiz ANC yanıtı yok sayıldı: %@"), Self.hex(m.data)))
            }
            answered(m.group, m.code)
            anc = state
            log(String(format: L("ses modu %@ (desteklenen: %@)"), state.current.rawValue, state.available.map(\.rawValue).sorted().joined(separator: ", ")))
        case (G.sass, FastPairMessage.SASS.notifyCapability):
            answered(m.group, m.code)
            sassCapability = Self.hex(m.data)
            log("SASS capability \(sassCapability ?? "")")
        case (G.sass, FastPairMessage.SASS.notifySwitchingPreference):
            answered(m.group, m.code)
            sassSwitchingPreference = Self.hex(m.data)
            log("SASS switching preference \(sassSwitchingPreference ?? "")")
        case (G.acknowledgement, FastPairMessage.Acknowledgement.nak):
            logFailure(m.data.first.map { String(format: "NAK(0x%02X)", $0) } ?? "NAK",
                       String(format: L("NAK neden %@ → %@"), m.data.first.map { String(format: "0x%02X", $0) } ?? "?", Self.hex(Array(m.data.dropFirst()))))
            // NAK data: reason, group, code of the refused message.
            guard m.data.count >= 3, let i = pending.firstIndex(where: { $0.request.group == m.data[1] && $0.request.code == m.data[2] })
            else { return }
            let name = Self.name(m.data[1], m.data[2])
            pending.remove(at: i)
            unsupported.insert(name)
            log(String(format: L("%@ desteklenmiyor (NAK)"), name))
        default:
            break       // BLE address, nonce, ACKs and unknown messages are ignored
        }
    }
}

extension FastPairAdapter: SelfTestReporting {
    var selfTestFields: [(String, String?)] {
        [("Fast Pair channel", channelOpen ? "open" : nil),
         ("Fast Pair model ID", modelID),
         ("Fast Pair firmware", firmware),
         ("Fast Pair battery", battery.map { b in [b.left, b.right, b.case].map { $0.level.map(String.init) ?? "-" }.joined(separator: "/") }),
         ("Fast Pair ANC", anc.map { "\($0.current.rawValue) of \($0.available.map(\.rawValue).sorted().joined(separator: ","))" }),
         ("SASS capability (0x11)", sassCapability),
         ("SASS switching preference (0x22)", sassSwitchingPreference),
         ("Fast Pair unsupported reads", unsupported.isEmpty ? nil : unsupported.sorted().joined(separator: ", "))]
    }
}

/// What the Fast Pair adapter read; there is nothing to change (read-only).
struct FastPairAdapterSection: View {
    @ObservedObject var adapter: FastPairAdapter

    var body: some View {
        Section {
            row("Model kimliği", adapter.modelID)
            row("Kulaklık yazılımı", adapter.firmware)
            if let m = adapter.remainingMinutes { row("Kalan süre", durationText(hours: Double(m) / 60)) }
            if let b = adapter.battery {
                row("Pil (sol · sağ · kutu)", [b.left, b.right, b.case].map(Self.batteryText).joined(separator: " · "))
            }
            if let anc = adapter.anc {
                row("Desteklenen modlar", FastPairANCState.Mode.allCases.filter(anc.available.contains).map(\.title).joined(separator: ", "))
                row("Etkin mod", anc.current.title)
            }
            if !adapter.unsupported.isEmpty {
                row("Yanıt vermeyen istekler", adapter.unsupported.sorted().joined(separator: ", "))
            }
            if adapter.modelID == nil && adapter.battery == nil && adapter.anc == nil {
                Text("Henüz veri gelmedi. Kulaklık Fast Pair mesaj kanalını açarsa burada görünür.").font(.caption).foregroundStyle(.secondary)
            }
        } header: {
            HStack { Text("Google Fast Pair verisi (deneysel)"); ExperimentalBadge() }
        } footer: {
            Text("Yalnız okunur; kulaklığa ayar yazılmaz. Donanımda test edilmedi.").font(.caption)
        }
    }

    /// "%72", "%72 ⚡︎" while charging, "–" when unknown.
    static func batteryText(_ b: FastPairBattery) -> String {
        guard let level = b.level else { return "–" }
        return b.charging ? percentText(level) + " ⚡︎" : percentText(level)
    }

    @ViewBuilder private func row(_ title: LocalizedStringKey, _ value: String?) -> some View {
        if let value { LabeledContent(title) { Text(verbatim: value).foregroundStyle(.secondary).textSelection(.enabled) } }
    }
}
