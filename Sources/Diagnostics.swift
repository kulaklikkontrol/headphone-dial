import AppKit
import Foundation
import IOBluetooth

/// In-app diagnostics for the experimental brand adapters: connection steps, the last protocol
/// frames and error codes, kept in memory only. Nothing leaves the Mac unless the user copies or
/// saves the report and shares it themselves (no telemetry, no server).
///
/// Recording is cheap and thread-safe (IOBluetooth and CoreBluetooth call back on the main queue,
/// but `RFCOMMLink` is not actor-isolated).
final class DiagnosticsLog: ObservableObject, @unchecked Sendable {
    static let shared = DiagnosticsLog()

    static let eventLimit = 200
    static let stepLimit = 200
    static let errorLimit = 50
    /// Bytes of each frame shown in the report ("short hex").
    static let hexBytes = 16
    /// Bytes kept per frame: the shown part plus enough to recognise a name or address that starts
    /// inside it and ends after the cut.
    static let keptBytes = hexBytes + 48
    /// Longer step lines are cut (a log line can carry a whole reply).
    static let stepLength = 300

    struct Event: Equatable {
        var date: Date
        var outgoing: Bool
        var kind: AdapterKind
        var command: String
        var length: Int
        /// The first bytes of the frame, raw: names and addresses are masked when the report is
        /// built, before the hex is shortened, so a MAC or name across the cut never leaks.
        var bytes: [UInt8]

        /// Unmasked short hex (tests and debugging only; the report uses `DiagnosticsPrivacy.maskedHex`).
        var hex: String { DiagnosticsPrivacy.maskedHex(bytes, length: length, names: [], addresses: []) }
    }

    struct Step: Equatable {
        var date: Date
        var text: String
    }

    struct Failure: Equatable {
        var date: Date
        var kind: AdapterKind
        var code: String
        var detail: String
    }

    private let lock = NSLock()
    private var events: [Event] = []
    private var steps: [Step] = []
    private var failures: [Failure] = []
    /// Bluetooth names and addresses seen this run, so the report can mask them in every line.
    private var names: Set<String> = []
    private var addresses: Set<String> = []
    private let now: () -> Date

    init(now: @escaping () -> Date = Date.init) {
        self.now = now
    }

    // MARK: Recording

    func sent(_ bytes: [UInt8], kind: AdapterKind) { record(bytes, outgoing: true, kind: kind) }
    func received(_ bytes: [UInt8], kind: AdapterKind) { record(bytes, outgoing: false, kind: kind) }

    func step(_ text: String) {
        let step = Step(date: now(), text: String(text.prefix(Self.stepLength)))
        locked {
            steps.append(step)
            if steps.count > Self.stepLimit { steps.removeFirst(steps.count - Self.stepLimit) }
        }
    }

    /// `code` is short and stable (LINK, WRITE, CHANNEL_CLOSED, ADAPTER, DECODE); an IOReturn in
    /// the detail is appended to it, e.g. "CHANNEL_CLOSED(0xe00002bc)".
    func error(_ kind: AdapterKind, code: String, detail: String) {
        var code = code
        if let status = detail.range(of: "0x[0-9A-Fa-f]{8}", options: .regularExpression) {
            code += "(\(detail[status].lowercased()))"
        }
        let failure = Failure(date: now(), kind: kind, code: code, detail: String(detail.prefix(Self.stepLength)))
        locked {
            failures.append(failure)
            if failures.count > Self.errorLimit { failures.removeFirst(failures.count - Self.errorLimit) }
        }
        let change = { self.objectWillChange.send() }
        if Thread.isMainThread { change() } else { DispatchQueue.main.async(execute: change) }
    }

    func remember(name: String?, address: String?) {
        locked {
            if let name, !name.isEmpty { names.insert(name) }
            if let address, !address.isEmpty { addresses.insert(address) }
        }
    }

    func hasErrors(for kind: AdapterKind) -> Bool { locked { failures.contains { $0.kind == kind } } }

    /// True once any experimental adapter reported an error, connected or not (the menu shortcut
    /// must stay reachable after a failed connection).
    var hasExperimentalErrors: Bool { locked { failures.contains { $0.kind.isExperimental } } }

    func reset() {
        locked { events = []; steps = []; failures = []; names = []; addresses = [] }
        let change = { self.objectWillChange.send() }
        if Thread.isMainThread { change() } else { DispatchQueue.main.async(execute: change) }
    }

    struct Snapshot {
        var events: [Event]
        var steps: [Step]
        var failures: [Failure]
        var names: Set<String>
        var addresses: Set<String>
    }

    var snapshot: Snapshot { locked { Snapshot(events: events, steps: steps, failures: failures, names: names, addresses: addresses) } }

    private func record(_ bytes: [UInt8], outgoing: Bool, kind: AdapterKind) {
        let event = Event(date: now(), outgoing: outgoing, kind: kind, command: Self.commandID(kind: kind, bytes: bytes),
                          length: bytes.count, bytes: Array(bytes.prefix(Self.keptBytes)))
        locked {
            events.append(event)
            if events.count > Self.eventLimit { events.removeFirst(events.count - Self.eventLimit) }
        }
    }

    private func locked<T>(_ body: () -> T) -> T {
        lock.lock()
        defer { lock.unlock() }
        return body()
    }

    // MARK: Command IDs

    /// Best-effort command number from each brand's frame header (docs/protocols/*.md); "-" when the
    /// bytes do not start a frame (a continuation, or an unknown layout).
    static func commandID(kind: AdapterKind, bytes b: [UInt8]) -> String {
        func u16(_ hi: UInt8, _ lo: UInt8) -> String { String(format: "0x%04X", Int(hi) << 8 | Int(lo)) }
        func u8(_ v: UInt8) -> String { String(format: "0x%02X", v) }
        switch kind {
        case .sony:
            // 3E kind seq len(4, BE) payload… sum 3C; the first payload byte is the command.
            guard b.count >= 7, b[0] == 0x3E else { return "-" }
            let length = b[3...6].reduce(0) { $0 << 8 | Int($1) }
            return length > 0 && b.count > 7 ? "\(u8(b[1]))/\(u8(b[7]))" : u8(b[1])
        case .sennheiser:
            guard b.count >= 8, b[0] == 0xFF, b[1] == 0x03 else { return "-" }
            return u16(b[6], b[7])
        case .bose:
            // block, function, flags (operator in the low 4 bits), length.
            guard b.count >= 4 else { return "-" }
            return String(format: "%02X.%02X op%d", b[0], b[1], b[2] & 0x0F)
        case .huawei:
            guard b.count >= 6, b[0] == 0x5A else { return "-" }
            return u16(b[4], b[5])
        case .technics:
            guard b.count >= 6, b[0] == 0x05 else { return "-" }
            return u16(b[5], b[4])
        case .jbl:
            if b.count >= 6, b[0] == 0x05 { return u16(b[5], b[4]) }   // Tune 770NC / 670NC
            guard b.count >= 2, b[0] == 0xAA else { return "-" }
            return u8(b[1])
        case .cmf:
            guard b.count >= 5, b[0] == 0x55 else { return "-" }
            return u16(b[4], b[3])
        case .redmi:
            guard b.count >= 5, b[0] == 0xFE else { return "-" }
            return u8(b[4])
        case .qcy:
            guard b.count >= 4, b[0] == 0xFF else { return "-" }
            return u8(b[2])
        case .realme:
            guard b.count >= 6, b[0] == 0xAA else { return "-" }
            return u16(b[4], b[5])
        case .samsung:
            guard b.count >= 4, b[0] == 0xFD || b[0] == 0xFE else { return "-" }
            return u8(b[3])
        case .fastPair:
            guard b.count >= 2 else { return "-" }
            return String(format: "%02X.%02X", b[0], b[1])
        case .generic:
            return "-"
        }
    }
}

extension AdapterKind {
    /// Every brand adapter except Sony's own (verified on WH-1000XM5) and the plain macOS layer.
    var isExperimental: Bool { self != .sony && self != .generic }

    static let all: [AdapterKind] = [.sony, .generic, .fastPair, .sennheiser, .bose, .huawei, .technics, .jbl, .samsung, .cmf, .redmi, .qcy, .realme]
}

// MARK: - Privacy

enum DiagnosticsPrivacy {
    /// Keeps the manufacturer half (OUI) of a Bluetooth address, masks the device half.
    static func maskAddress(_ address: String) -> String {
        let parts = address.split(whereSeparator: { $0 == ":" || $0 == "-" }).map(String.init)
        guard parts.count == 6 else { return "XX:XX:XX:XX:XX:XX" }
        return (parts.prefix(3).map { $0.uppercased() } + ["XX", "XX", "XX"]).joined(separator: ":")
    }

    private static let macPattern = try! NSRegularExpression(
        pattern: "(?<![0-9A-Fa-f])([0-9A-Fa-f]{2}([:-])[0-9A-Fa-f]{2}\\2[0-9A-Fa-f]{2})\\2[0-9A-Fa-f]{2}\\2[0-9A-Fa-f]{2}\\2[0-9A-Fa-f]{2}(?![0-9A-Fa-f])")

    /// Every "AA:BB:CC:DD:EE:FF" or "AA-BB-…" in the text loses its last three bytes.
    static func maskAddresses(_ text: String) -> String {
        macPattern.stringByReplacingMatches(in: text, range: NSRange(text.startIndex..., in: text),
                                            withTemplate: "$1$2XX$2XX$2XX")
    }

    /// Words that name a product, not a person. Everything else in a Bluetooth name is masked.
    static let productWords: Set<String> = {
        var words: Set<String> = [
            "headphones", "headphone", "headset", "earbuds", "earbud", "buds", "ear", "ears", "pods", "airpods", "beats",
            "pro", "max", "plus", "mini", "lite", "live", "gen", "wireless", "true", "tws", "anc", "nc", "le", "bt",
            "bluetooth", "audio", "sound", "studio", "sport", "free", "open", "noise", "cancelling", "canceling",
            "quietcomfort", "ultra", "demo", "se", "fit", "flex", "neo", "classic", "edition", "series", "of", "and", "the",
            "kulaklık", "kulaklığı", "kablosuz", "mac", "macbook", "imac", "iphone", "ipad", "pixel", "galaxy", "phone"
        ]
        for brand in BrandCatalog.brands {
            for text in [brand.displayName] + brand.nameMarkers + brand.models.flatMap({ [$0.name] + $0.btNamePatterns }) {
                for word in text.lowercased().split(whereSeparator: { !$0.isLetter && !$0.isNumber }) { words.insert(String(word)) }
            }
        }
        return words
    }()

    /// Possessive endings that stay after a masked name ("•••'s", "•••'nin"). Anything else after an
    /// apostrophe is part of the name (O’Connor).
    static let possessives: Set<String> = ["s", "", "nin", "nın", "nun", "nün", "in", "ın", "un", "ün"]

    /// A word is a product word when it is known, or when it carries a model number whose letter
    /// runs are short or known (WH-1000XM5, QC45, Buds2, LIVE770NC). "Ayse1990" is a name.
    static func isProductWord(_ word: Substring) -> Bool {
        let word = word.lowercased()
        if productWords.contains(word) { return true }
        guard word.contains(where: \.isNumber) else { return false }
        return word.split(whereSeparator: { !$0.isLetter }).allSatisfy { $0.count <= 2 || productWords.contains(String($0)) }
    }

    private static func split(_ token: String) -> (base: String, suffix: String) {
        guard let mark = token.lastIndex(where: { $0 == "'" || $0 == "’" }) else { return (token, "") }
        let after = token[token.index(after: mark)...]
        guard possessives.contains(after.lowercased()), mark > token.startIndex else { return (token, "") }
        return (String(token[..<mark]), String(token[mark...]))
    }

    private static func isPersonal(_ base: String) -> Bool {
        let words = base.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
        return !words.isEmpty && !words.allSatisfy(isProductWord)
    }

    /// "Ayşe Yılmaz's Pixel Buds Pro" → "••• •••'s Pixel Buds Pro". A word stays when it is a known
    /// product word or a model number; possessive endings ('s, 'nin) stay.
    static func maskName(_ name: String) -> String {
        name.split(separator: " ", omittingEmptySubsequences: false).map { token -> String in
            let (base, suffix) = split(String(token))
            return isPersonal(base) ? "•••" + suffix : String(token)
        }.joined(separator: " ")
    }

    /// The parts of a name that are masked (whole tokens and their words, 3+ characters), so they
    /// can be found anywhere else: in a log line or inside a frame.
    static func personalParts(_ name: String) -> [String] {
        var parts: [String] = []
        for token in name.split(separator: " ") {
            let base = split(String(token)).base
            guard isPersonal(base) else { continue }
            parts.append(base)
            parts += base.split(whereSeparator: { !$0.isLetter && !$0.isNumber })
                .filter { !isProductWord($0) }.map(String.init)
        }
        return Array(Set(parts.filter { $0.count >= 3 })).sorted { $0.count > $1.count }
    }

    /// Bose names the source playing now by its address: often a phone the app has never seen otherwise.
    static func sourceAddresses(in events: [DiagnosticsLog.Event]) -> [String] {
        var found: Set<String> = []
        for bytes in events.filter({ $0.kind == .bose }).map(\.bytes) where bytes.count >= 13 {
            for i in 0...(bytes.count - 13) where bytes[i] == 0x05 && bytes[i + 1] == 0x01 && bytes[i + 3] >= 9 {
                guard let source = BoseSource(Array(bytes[(i + 4)..<(i + 13)])), source.active == 1 else { continue }
                found.insert(source.mac.map { String(format: "%02X", $0) }.joined(separator: ":"))
            }
        }
        return Array(found)
    }

    /// Short hex of a frame with every known address's device half and every personal name part
    /// replaced by XX first, then cut to `limit` bytes ("…" when the frame was longer).
    static func maskedHex(_ bytes: [UInt8], length: Int, names: [String], addresses: [String],
                          limit: Int = DiagnosticsLog.hexBytes) -> String {
        var masked = [Bool](repeating: false, count: bytes.count)
        func mask(_ needle: [UInt8]) {
            guard !needle.isEmpty, needle.count <= bytes.count else { return }
            for i in 0...(bytes.count - needle.count) where Array(bytes[i..<(i + needle.count)]) == needle {
                for j in i..<(i + needle.count) { masked[j] = true }
            }
        }
        for address in addresses {
            let parts = address.split(whereSeparator: { $0 == ":" || $0 == "-" }).compactMap { UInt8($0, radix: 16) }
            guard parts.count == 6 else { continue }
            // The device half alone is enough to identify the headphones; either byte order.
            mask(Array(parts[3...]))
            mask(Array(parts[3...].reversed()))
        }
        for part in names.flatMap(personalParts) {
            for variant in Set([part, part.lowercased(), part.uppercased()]) { mask(Array(variant.utf8)) }
        }
        let shown = bytes.indices.prefix(limit).map { masked[$0] ? "XX" : String(format: "%02X", bytes[$0]) }
            .joined(separator: " ")
        return length > limit ? shown + " …" : shown
    }

    /// Masks the given names and addresses wherever they appear (any separator, either byte order),
    /// then any other address-shaped text.
    static func scrub(_ text: String, names: [String], addresses: [String]) -> String {
        var out = text
        for name in names.filter({ !$0.isEmpty }).sorted(by: { $0.count > $1.count }) {
            out = out.replacingOccurrences(of: name, with: maskName(name))
        }
        // A name part on its own ("Ayşe" in "Ayşe connected"), whole words only, any case.
        for part in Set(names.flatMap(personalParts)).sorted(by: { $0.count > $1.count }) {
            let escaped = NSRegularExpression.escapedPattern(for: part)
            guard let regex = try? NSRegularExpression(pattern: "(?<![\\p{L}\\p{N}])\(escaped)(?![\\p{L}\\p{N}])",
                                                       options: .caseInsensitive) else { continue }
            out = regex.stringByReplacingMatches(in: out, range: NSRange(out.startIndex..., in: out), withTemplate: "•••")
        }
        for address in addresses {
            let bytes = address.split(whereSeparator: { $0 == ":" || $0 == "-" }).map { $0.uppercased() }
            guard bytes.count == 6 else { continue }
            let masked = maskAddress(address)
            for order in [bytes, bytes.reversed()] {
                for separator in [":", "-", " ", ""] {
                    out = out.replacingOccurrences(of: order.joined(separator: separator), with: masked,
                                                   options: .caseInsensitive)
                }
            }
        }
        return maskAddresses(out)
    }
}

// MARK: - Report

@MainActor
enum DiagnosticsReport {
    /// The report stays small enough for a TestFlight feedback box.
    nonisolated static let byteLimit = 64 * 1024

    /// Only testers have a TestFlight feedback box to paste the report into.
    nonisolated static func copiedMessage(_ channel: BuildChannel) -> String {
        channel == .testFlight ? L("Rapor panoya kopyalandı. TestFlight geri bildirimine yapıştırabilirsin.") : L("Rapor panoya kopyalandı.")
    }

    nonisolated static var macModel: String {
        var size = 0
        guard sysctlbyname("hw.model", nil, &size, nil, 0) == 0, size > 0 else { return "?" }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.model", &buffer, &size, nil, 0) == 0 else { return "?" }
        return String(cString: buffer)
    }

    /// `localize` is the app's `L` (the user's language); tests pass a table to check English.
    static func build(_ hp: HeadphoneController, log: DiagnosticsLog = .shared,
                      appVersion: String = HardwareSelfTest.bundleVersion,
                      macOS: String = ProcessInfo.processInfo.operatingSystemVersionString,
                      macModel: String = DiagnosticsReport.macModel,
                      hostAddress: String? = HeadphoneController.previewMode ? nil : IOBluetoothHostController.default()?.addressAsString(),
                      now: Date = Date(), byteLimit: Int = DiagnosticsReport.byteLimit,
                      localize: (String) -> String = { L($0) }) -> String {
        let snap = log.snapshot
        let identity = hp.activeAdapter?.identity ?? hp.selectedSony?.identity
        let names = Array(snap.names) + [identity?.name, hp.deviceName].compactMap { $0 } + hp.pairedDevices.map(\.name)
        let addresses = Array(snap.addresses) + [identity?.address, hostAddress].compactMap { $0 } + hp.pairedDevices.map(\.mac)
            + DiagnosticsPrivacy.sourceAddresses(in: snap.events)
        func clean(_ s: String) -> String { DiagnosticsPrivacy.scrub(s, names: names, addresses: addresses) }
        func f(_ key: String, _ args: CVarArg...) -> String { String(format: localize(key), arguments: args) }

        let stamp = DateFormatter()
        stamp.locale = Locale(identifier: "en_US_POSIX")
        stamp.dateFormat = "yyyy-MM-dd HH:mm:ss.SSS"

        let model = hp.adapterKind == .sony ? hp.model.displayName : catalogModel(hp.brandMatch, localize: localize)
        var header = [
            localize("Bu rapor yalnız sen paylaşırsan gider"),
            f("Headphone Dial tanılama raporu · %@", stamp.string(from: now)),
            f("Uygulama %@ · %@", appVersion, hp.buildChannel.rawValue),
            "macOS \(macOS)",
            "Mac \(macModel)",
            f("Kulaklık %@ · %@", identity.map { DiagnosticsPrivacy.maskName($0.name) } ?? "-",
              identity.map { DiagnosticsPrivacy.maskAddress($0.address) } ?? "-"),
            f("Model %@ · model kimliği %@ · tanıma: %@ · ürün yazılımı %@", model, hp.brandMatch?.model?.id ?? "-",
              matchReason(hp.brandMatch, localize: localize), hp.firmware ?? "?")
        ]
        if let fp = hp.activeAdapter as? FastPairAdapter, let id = fp.modelID { header.append(f("Fast Pair model kimliği %@", id)) }
        if let vendor = identity?.vendorID {
            header.append(f("PnP üretici 0x%04X ürün %@", vendor, identity?.productID.map { String(format: "0x%04X", $0) } ?? "?"))
        } else {
            header.append("PnP -")
        }
        header.append(f("Adaptör %@ · %@ · denetim %@ · durum %@", hp.adapterKind.rawValue,
                        localize(hp.supportBadge == .tested ? "Doğrulandı" : "Deneysel"), hp.controlLevel.rawValue,
                        stateText(hp.state, localize: localize)))
        var seen = Set<AdapterKind>()
        let switches = ExperimentalAdapters.adapters.map(\.kind).filter { seen.insert($0).inserted }
            .map { "\($0.rawValue) \(localize(ExperimentalAdapters.isEnabled($0) ? "açık" : "kapalı"))" }
        header.append(f("Deneysel anahtarlar: %@", switches.joined(separator: ", ")))
        header = header.map(clean)

        var steps = snap.steps.map { "\(stamp.string(from: $0.date)) \(clean($0.text))" }
        var events = snap.events.map { e in
            let hex = clean(DiagnosticsPrivacy.maskedHex(e.bytes, length: e.length, names: names, addresses: addresses))
            return "\(stamp.string(from: e.date)) \(e.outgoing ? "TX" : "RX") \(e.kind.rawValue) "
                + f("komut %@ uzunluk %d", e.command, e.length) + " \(hex)"
        }
        var errors = snap.failures.map { "\(stamp.string(from: $0.date)) \($0.kind.rawValue) \($0.code) \(clean($0.detail))" }

        func render(dropped: Int) -> [String] {
            var lines = header
            if dropped > 0 { lines.append(f("Kırpıldı: %d KB sınırı için en eski %d satır çıkarıldı", kilobytes(byteLimit), dropped)) }
            lines.append("")
            lines.append("== " + f("Hatalar (%d)", errors.count) + " ==")
            lines += errors.isEmpty ? ["-"] : errors
            lines.append("")
            lines.append("== " + f("Bağlantı ve el sıkışma adımları (%d)", steps.count) + " ==")
            lines += steps.isEmpty ? ["-"] : steps
            lines.append("")
            lines.append("== " + f("Protokol olayları: son %d (en çok %d)", events.count, DiagnosticsLog.eventLimit) + " ==")
            lines += events.isEmpty ? ["-"] : events
            return lines
        }
        func size(_ lines: [String]) -> Int { lines.reduce(0) { $0 + $1.utf8.count + 1 } }

        // Oldest steps go first, then the oldest protocol events (the last 200 frames matter more
        // than the step log), errors last. The slack covers the "-" placeholders and the notice's
        // digits growing.
        var dropped = 0
        var total = size(render(dropped: 1)) + 32
        while total > byteLimit {
            let line: String
            if !steps.isEmpty { line = steps.removeFirst() }
            else if !events.isEmpty { line = events.removeFirst() }
            else if !errors.isEmpty { line = errors.removeFirst() }
            else { break }
            total -= line.utf8.count + 1
            dropped += 1
        }
        return capped(render(dropped: dropped).joined(separator: "\n"), byteLimit: byteLimit, localize: localize)
    }

    /// Hard cap for when the header alone is too big: cut on a character boundary and say so.
    nonisolated static func capped(_ text: String, byteLimit: Int, localize: (String) -> String) -> String {
        guard text.utf8.count > byteLimit else { return text }
        let marker = "\n" + String(format: localize("Rapor %d KB sınırında kesildi"), kilobytes(byteLimit))
        let room = byteLimit - marker.utf8.count
        guard room > 0 else { return String(decoding: Array(marker.utf8.prefix(max(byteLimit, 0))), as: UTF8.self) }
        var out = "", used = 0
        for ch in text {
            let n = String(ch).utf8.count
            if used + n > room { break }
            out.append(ch)
            used += n
        }
        return out + marker
    }

    /// Limit as shown to the user, rounded up so a sub-KB limit never reads "0 KB".
    nonisolated static func kilobytes(_ byteLimit: Int) -> Int { max(1, (byteLimit + 1023) / 1024) }

    nonisolated static func stateText(_ state: HeadphoneController.ConnectionState, localize: (String) -> String) -> String {
        switch state {
        case .connected: return localize("bağlı")
        case .connecting: return localize("bağlanıyor")
        case .searching: return localize("aranıyor")
        case .disconnected(let reason?): return localize("bağlı değil") + " — " + reason
        case .disconnected(nil): return localize("bağlı değil")
        }
    }

    /// The self-test's catalog text, in the user's language.
    nonisolated static func catalogModel(_ match: BrandMatch?, localize: (String) -> String) -> String {
        guard let match else { return localize("bilinmeyen marka") }
        if let model = match.model { return "\(match.brand.displayName) \(model.name)" }
        if !match.candidates.isEmpty {
            return "\(match.brand.displayName) " + String(format: localize("(şunlardan biri: %@)"),
                                                          match.candidates.map(\.name).joined(separator: ", "))
        }
        return "\(match.brand.displayName) " + localize("(model bilinmiyor)")
    }

    /// How the model was recognised, without the matched text (a name can hold a person's name).
    nonisolated static func matchReason(_ match: BrandMatch?, localize: (String) -> String) -> String {
        switch match?.reason {
        case .modelName?: return localize("model adı")
        case .familyName?: return localize("seri adı")
        case .productID?: return localize("ürün kimliği")
        case .fastPairModel?: return localize("Fast Pair model kimliği")
        case .serviceUUID?: return localize("servis UUID'si")
        case .brandName?: return localize("marka adı")
        case .vendorID?: return localize("üretici kimliği")
        case .deviceInfo?: return localize("LE cihaz bilgisi")
        case nil: return "-"
        }
    }

    /// The one report both export paths use (clipboard and file), so they can never differ.
    /// Tests swap the builder to keep IOBluetooth out.
    static var exportBuilder: (HeadphoneController) -> String = { build($0) }

    static func copy(_ hp: HeadphoneController, pasteboard: NSPasteboard = .general) {
        pasteboard.clearContents()
        pasteboard.setString(exportBuilder(hp), forType: .string)
    }

    static var fileName: String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyyMMdd-HHmm"
        return "HeadphoneDial-diagnostics-\(f.string(from: Date())).txt"
    }

    /// Save panel (user-selected file, sandbox-safe). Returns false when cancelled or the write failed.
    @discardableResult
    static func save(_ hp: HeadphoneController) -> Bool {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.plainText]
        panel.nameFieldStringValue = fileName
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return false }
        return write(hp, to: url)
    }

    static func write(_ hp: HeadphoneController, to url: URL) -> Bool {
        do {
            try exportBuilder(hp).write(to: url, atomically: true, encoding: .utf8)
            return true
        } catch {
            return false
        }
    }
}
