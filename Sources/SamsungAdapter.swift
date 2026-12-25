// Source:  [GBB] GalaxyBuds-BatteryLevel, rev e01596e, buds_battery.py, MIT licence, read 25.11.2026.
//          Summarised in docs/protocols/samsung.md (rows quoted as [GBB] below). Only protocol facts
//          were taken (UUIDs, start bytes, message codes, battery byte positions); no code was copied.
// Scope:   OLD generation only: Galaxy Buds (2019), Buds+, Buds Live, Buds Pro. Buds2 and newer are
//          deliberately not matched: their only description has an indirect GPL origin and is not used.
// Status:  EXPERIMENTAL - not tested on real Samsung earbuds. Passive: the app never writes to the
//          channel, it only reads the battery messages the earbuds send by themselves ([GBB]: listen only).
import Foundation

/// Battery levels from one old-generation status message.
struct SamsungBudsStatus: Equatable {
    var left: Int
    var right: Int
    var caseLevel: Int?
}

/// Which byte layout a message uses ([GBB] parse_message*).
enum SamsungBudsLayout: Equatable {
    /// Galaxy Buds (2019): start FE, L = data[5], R = data[6].
    case buds2019
    /// Buds+ / Live / Pro: start FD, L = data[6], R = data[7], case data[10] or data[11].
    case budsPlus

    var startByte: UInt8 { self == .buds2019 ? 0xFE : 0xFD }   // [GBB] Çerçeve: başlangıç baytı

    static let statusMessages: Set<UInt8> = [96, 97]            // [GBB] Çerçeve: data[3] = 96 / 97 pil-durum

    /// Start byte and message code say "battery message", whether or not the rest parses.
    func isStatusMessage(_ data: [UInt8]) -> Bool {
        data.count > 3 && data[0] == startByte && Self.statusMessages.contains(data[3])
    }

    /// Nil for anything that is not a well-formed battery message of this layout (wrong start byte,
    /// other message code, too short, a level above 100).
    func parse(_ data: [UInt8]) -> SamsungBudsStatus? {
        guard isStatusMessage(data) else { return nil }
        switch self {
        case .buds2019:
            guard data.count > 6 else { return nil }
            return Self.status(data[5], data[6], nil)                   // [GBB] Pil: data[5..6]
        case .budsPlus:
            guard data.count > 7 else { return nil }
            // [GBB] Pil: kutu [10/11]. Assumption (unverified): [10] in message 97, [11] in message 96.
            let caseIndex = data[3] == 97 ? 10 : 11
            let caseByte: UInt8? = data.count > caseIndex ? data[caseIndex] : nil
            if let c = caseByte, c > 100 { return Self.status(data[6], data[7], nil) }
            return Self.status(data[6], data[7], caseByte)              // [GBB] Pil: data[6..7]
        }
    }

    private static func status(_ l: UInt8, _ r: UInt8, _ c: UInt8?) -> SamsungBudsStatus? {
        guard l <= 100, r <= 100 else { return nil }
        return SamsungBudsStatus(left: Int(l), right: Int(r), caseLevel: c.map(Int.init))
    }

    /// Old-generation names only (exact, after dropping a "(…)" suffix the user may add).
    static func layout(forName name: String) -> SamsungBudsLayout? {
        var n = name.lowercased()
        if let paren = n.firstIndex(of: "(") { n = String(n[..<paren]) }
        n = n.trimmingCharacters(in: .whitespaces)
        switch n {
        case "galaxy buds": return .buds2019
        case "galaxy buds+", "galaxy buds plus", "galaxy buds live", "galaxy buds pro": return .budsPlus
        default: return nil
        }
    }
}

/// Shared passive behaviour of the two old-generation Samsung adapters. Passive, so no reply timer;
/// VendorSessionAdapter withdraws the reported battery when the channel ends (back to macOS's).
@MainActor
class SamsungBudsBaseAdapter: VendorSessionAdapter {
    override class var label: String { "Samsung" }
    class var layout: SamsungBudsLayout { .budsPlus }

    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard ExperimentalAdapters.ownSwitchAllows(kind), id.isAudio,   // own switch: HuaweiAdapter.swift
              SamsungBudsLayout.layout(forName: id.name) == layout else { return 0 }
        return id.serviceUUIDs.contains(serviceUUID) ? 60 : 55
    }

    private(set) var status: SamsungBudsStatus?
    private(set) var ignoredMessages = 0

    // [GBB]: the script only listens, so nothing is ever written.
    override func channelDidOpen() -> [[UInt8]] { [] }
    override func vendorRefresh() -> [[UInt8]] { [] }
    override func sessionEnded() { status = nil }

    /// Assumption (unverified): one RFCOMM read carries one message, as in [GBB]'s read loop.
    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        _ = noted([bytes], { $0 })
        guard let s = Self.layout.parse(bytes) else {
            ignoredMessages += 1
            // Other message codes are normal traffic; only a battery message that fails to parse is an error.
            if Self.layout.isStatusMessage(bytes) {
                logFailure("PARSE", String(format: L("bozuk pil mesajı atlandı: %@"), Self.hex(bytes)))
            }
            return []
        }
        status = s
        var b = BatteryLevels()
        // An earbud that is off cannot report its own level: 0 is "unknown", as for the other brands.
        b.left = s.left > 0 ? s.left : nil
        b.right = s.right > 0 ? s.right : nil
        b.caseLevel = s.caseLevel
        log(String(format: L("pil sol %@, sağ %@, kutu %@"), percentText(s.left), percentText(s.right),
                   s.caseLevel.map(percentText) ?? "?"))
        reportBattery(b)
        return []
    }
}

/// Galaxy Buds+, Buds Live, Buds Pro (SPP, start byte FD).
@MainActor
final class SamsungBudsAdapter: SamsungBudsBaseAdapter {
    override class var kind: AdapterKind { .samsung }
    override class var serviceUUID: String { "00001101-0000-1000-8000-00805F9B34FB" }   // [GBB] Taşıma: Buds+/Live/Pro SPP
    override class var layout: SamsungBudsLayout { .budsPlus }
}

/// Galaxy Buds (2019) (own RFCOMM UUID, start byte FE).
@MainActor
final class SamsungBuds2019Adapter: SamsungBudsBaseAdapter {
    override class var kind: AdapterKind { .samsung }
    override class var serviceUUID: String { "00001102-0000-1000-8000-00805F9B34FD" }   // [GBB] Taşıma: Buds (2019)
    override class var layout: SamsungBudsLayout { .buds2019 }
}
