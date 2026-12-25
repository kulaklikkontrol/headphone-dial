// Sources: docs/protocols/bose.md, which summarises bosectl (rev d712d95, MIT licence, NOTES.md and
//          README.md, cited there as [BOSECTL]). Only protocol facts were taken; no code was copied.
//          bosectl is reverse engineered; Bose publishes no protocol document.
// Status:  EXPERIMENTAL - not tested on real Bose headphones. Reads battery [2.2], mode [31.3],
//          noise cancelling [1.5], EQ [1.7] and audio source [5.1]. Writes only what the notes list
//          as working without authentication: mode START [31.3], EQ SETGET [1.7] and routing
//          START [4.12]. Block 18 (cloud backed challenge-response) and every write the notes mark
//          as auth-gated are never sent, and an error 5 (auth) reply blocks that command for the
//          session: there is no attempt to get around it. Anything else falls back to the generic layer.
import SwiftUI

/// One BMAP packet [bose.md "Paket"]: block · function · flags · length · payload, where
/// flags = device ID << 6 | port << 4 | operator.
struct BMAPFrame: Equatable {
    /// [bose.md "Paket"] operator, low 4 bits of the flags byte.
    enum Operator: UInt8 {
        case set = 0, get = 1, setGet = 2, status = 3, error = 4, start = 5, result = 6, processing = 7
    }

    var block: UInt8
    var function: UInt8
    var op: Operator
    var payload: [UInt8] = []
    var deviceID: UInt8 = 0
    var port: UInt8 = 0

    var key: BMAPKey { BMAPKey(block: block, function: function) }

    var bytes: [UInt8] {
        [block, function, (deviceID & 0x03) << 6 | (port & 0x03) << 4 | op.rawValue, UInt8(payload.count)] + payload
    }

    enum ParseError: Error, Equatable { case invalidOperator(UInt8) }

    /// Takes every complete packet off the front of `buffer`; a partial one stays. BMAP has no
    /// start byte to resync on, so an unknown operator empties the buffer and throws.
    static func parseMany(_ buffer: inout [UInt8]) throws -> [BMAPFrame] {
        var out: [BMAPFrame] = []
        var i = 0
        defer { buffer.removeFirst(min(i, buffer.count)) }
        while buffer.count - i >= 4 {
            let flags = buffer[i + 2]
            guard let op = Operator(rawValue: flags & 0x0F) else {
                i = buffer.count
                throw ParseError.invalidOperator(flags & 0x0F)
            }
            let length = Int(buffer[i + 3])
            guard buffer.count - i >= 4 + length else { break }
            out.append(BMAPFrame(block: buffer[i], function: buffer[i + 1], op: op,
                                 payload: Array(buffer[i + 4..<i + 4 + length]),
                                 deviceID: flags >> 6, port: (flags >> 4) & 0x03))
            i += 4 + length
        }
        return out
    }
}

struct BMAPKey: Hashable, CustomStringConvertible {
    var block: UInt8
    var function: UInt8
    var description: String { "[\(block).\(function)]" }

    /// [bose.md "Pil"] battery, GET.
    static let battery = BMAPKey(block: 2, function: 2)
    /// [bose.md "ANC / mod"] AudioModes.CurrentMode: GET, START switches mode.
    static let mode = BMAPKey(block: 31, function: 3)
    /// [bose.md "ANC / mod"] noise cancelling level: read only here (SET is auth-gated on some models).
    static let cnc = BMAPKey(block: 1, function: 5)
    /// [bose.md "EQ"] 3-band EQ: GET, SETGET.
    static let eq = BMAPKey(block: 1, function: 7)
    /// [bose.md "Kaynak değiştirme"] DevMgmt.Routing: START moves audio to another multipoint device.
    static let routing = BMAPKey(block: 4, function: 12)
    /// [bose.md "Kaynak değiştirme"] AudioMgmt.Source: GET, active source.
    static let source = BMAPKey(block: 5, function: 1)
    /// [bose.md "Kimlik doğrulama"] cloud backed authentication: never sent.
    static let authBlock: UInt8 = 18
}

/// Battery reply [bose.md "Pil"]: headphones send [level, ff, ff, 00]; earbuds send 4-byte records
/// [level, ff, ff, component] with component 1 right, 2 left, 3 case, 4 combined.
func boseBattery(_ payload: [UInt8]) -> BatteryLevels? {
    var levels = BatteryLevels()
    var combined: Int?
    func valid(_ b: UInt8) -> Int? { b <= 100 ? Int(b) : nil }
    if payload.count >= 4, payload.count % 4 == 0 {
        for r in stride(from: 0, to: payload.count, by: 4) {
            guard let level = valid(payload[r]) else { continue }
            switch payload[r + 3] {
            case 0: levels.main = level
            case 1: levels.right = level
            case 2: levels.left = level
            case 3: levels.caseLevel = level
            case 4: combined = level
            default: continue
            }
        }
    } else if let first = payload.first {
        levels.main = valid(first)
    }
    if levels.left == nil, levels.right == nil, levels.main == nil { levels.main = combined }
    return levels.isEmpty ? nil : levels
}

/// EQ band [bose.md "EQ"]: [min, max, current (signed), band ID]; band 0 bass, 1 mid, 2 treble.
struct BoseEQBand: Equatable, Identifiable {
    var band: UInt8
    var min: Int
    var max: Int
    var value: Int
    var id: UInt8 { band }

    var title: String {
        switch band {
        case 0: return L("Bas")
        case 1: return L("Orta")
        case 2: return L("Tiz")
        default: return String(format: L("Bant %d"), Int(band))
        }
    }

    static func parse(_ payload: [UInt8]) -> [BoseEQBand]? {
        guard payload.count >= 4, payload.count % 4 == 0 else { return nil }
        return stride(from: 0, to: payload.count, by: 4).map { r in
            BoseEQBand(band: payload[r + 3], min: Int(Int8(bitPattern: payload[r])),
                       max: Int(Int8(bitPattern: payload[r + 1])), value: Int(Int8(bitPattern: payload[r + 2])))
        }
    }
}

/// Active source [bose.md "Kaynak değiştirme"]: [supported bitset (2)][active][MAC (6)].
struct BoseSource: Equatable {
    var active: UInt8
    var mac: [UInt8]

    init?(_ payload: [UInt8]) {
        guard payload.count >= 3 else { return nil }
        active = payload[2]
        mac = payload.count >= 9 ? Array(payload[3..<9]) : []
    }

    var title: String {
        switch active {
        case 0: return L("Yok")
        case 1: return "Bluetooth" + (mac.isEmpty ? "" : " · " + BoseAdapter.macText(mac))
        case 2: return "AUX"
        default: return String(format: L("Bilinmiyor (%d)"), Int(active))
        }
    }
}

/// Bose QC / NC headphones and earbuds over BMAP (SPP).
@MainActor
final class BoseAdapter: VendorLayerAdapter {
    override class var kind: AdapterKind { .bose }
    /// [bose.md "Taşıma"] Serial Port Profile; the channel comes from the SDP record.
    override class var serviceUUID: String { "00001101-0000-1000-8000-00805F9B34FB" }
    override class var label: String { "Bose" }

    static let companyID: UInt16 = 0x009E
    /// [bose.md "Model kimliği"] product IDs.
    static let productIDs: Set<UInt16> = [0x4082, 0x4062, 0x4024, 0x4039, 0x4075, 0x4066, 0x4072]
    static let timeout: TimeInterval = 3

    /// Bose by vendor / product ID or name; above Fast Pair (50).
    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard id.isAudio else { return 0 }
        if id.vendorID == companyID { return 58 }
        return id.name.lowercased().contains("bose") ? 58 : 0
    }

    /// The only packets this adapter may send. GET reads anything outside block 18; the three
    /// writes are the ones bose.md lists as working without authentication.
    static func isAllowed(_ f: BMAPFrame) -> Bool {
        guard f.block != BMAPKey.authBlock else { return false }
        switch f.op {
        case .get: return true
        case .start: return f.key == .mode || f.key == .routing   // [bose.md "ANC / mod"], ["Kaynak değiştirme"]
        case .setGet: return f.key == .eq                         // [bose.md "EQ"]
        default: return false
        }
    }

    static func get(_ key: BMAPKey) -> BMAPFrame { BMAPFrame(block: key.block, function: key.function, op: .get) }
    /// [bose.md "ANC / mod"] [31,3,0x05,2,mode,voice prompt]; no voice prompt.
    static func startMode(_ index: UInt8) -> BMAPFrame { BMAPFrame(block: 31, function: 3, op: .start, payload: [index, 0]) }
    /// [bose.md "EQ"] [1,7,0x02,2,value,band].
    static func setEQ(band: UInt8, value: Int) -> BMAPFrame {
        BMAPFrame(block: 1, function: 7, op: .setGet, payload: [UInt8(bitPattern: Int8(Swift.max(-10, Swift.min(10, value)))), band])
    }
    /// [bose.md "Kaynak değiştirme"] [4,12,0x05,7,0x82,MAC]; MAC byte order not verified on hardware.
    static func startRouting(_ mac: [UInt8]) -> BMAPFrame { BMAPFrame(block: 4, function: 12, op: .start, payload: [0x82] + mac) }

    static let startRequests: [BMAPFrame] = [get(.battery), get(.mode), get(.cnc), get(.eq), get(.source)]

    var now: () -> Date = Date.init

    private var buffer: [UInt8] = []
    private var queue: [BMAPFrame] = []
    private(set) var inFlight: BMAPFrame?
    private var sentAt: Date?
    /// Commands the headphones answered with error 5 (authentication): not sent again this session.
    private(set) var authBlocked: Set<BMAPKey> = []
    private(set) var battery: BatteryLevels?
    private(set) var modeIndex: UInt8?
    /// [1.5]: steps, current step, enabled.
    private(set) var cnc: (steps: Int, current: Int, enabled: Bool)?
    private(set) var eq: [BoseEQBand] = []
    private(set) var source: BoseSource?

    override func channelDidOpen() -> [[UInt8]] {
        buffer = []
        inFlight = nil
        sentAt = nil
        authBlocked = []
        queue = Self.startRequests
        return next()
    }

    override func vendorRefresh() -> [[UInt8]] {
        var out = expire()
        for key in [BMAPKey.battery, .source] where inFlight?.key != key && !queue.contains(where: { $0.key == key && $0.op == .get }) {
            queue.append(Self.get(key))
        }
        out += next()
        return out
    }

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        var out = expire()
        buffer += bytes
        let frames: [BMAPFrame]
        do { frames = try BMAPFrame.parseMany(&buffer) } catch {
            logFailure("PARSE", String(format: L("bozuk paket (operatör geçersiz), tampon temizlendi: %@"), Self.hex(bytes)))
            frames = []
        }
        for f in noted(frames, { $0.bytes }) {
            if let req = inFlight, f.key == req.key, [.status, .result, .error, .processing].contains(f.op) {
                if f.op == .processing { sentAt = now(); continue }   // still working: keep waiting
                inFlight = nil
                sentAt = nil
                handle(f, request: req)
            } else if f.op == .status, [BMAPKey.battery, .mode, .cnc, .eq, .source].contains(f.key) {
                handle(f, request: nil)   // unsolicited change notice
            } else {
                log(String(format: L("bilinmeyen paket %@ yok sayıldı"), Self.hex(f.bytes)))
            }
        }
        out += next()
        return out
    }

    // MARK: Writes (Headphones tab)

    /// Mode index [bose.md "ANC / mod"]: 0 Quiet, 1 Aware, 2 Immersion, 3 Cinema, 4 Home, 5-10 custom.
    func setMode(_ index: UInt8) {
        guard index <= 10 else { return }
        enqueue(Self.startMode(index))
    }

    func setEQ(band: UInt8, value: Int) { enqueue(Self.setEQ(band: band, value: value)) }

    /// Moves audio to the multipoint device with this Bluetooth address (e.g. this Mac).
    func routeAudio(toMAC mac: [UInt8]) {
        guard mac.count == 6 else { log(L("geçersiz Bluetooth adresi, yönlendirme gönderilmedi")); return }
        enqueue(Self.startRouting(mac))
    }

    /// "AA:BB:CC:DD:EE:FF" (or "-" separated) to 6 bytes, in written order.
    nonisolated static func macBytes(_ text: String) -> [UInt8]? {
        let parts = text.split(whereSeparator: { $0 == ":" || $0 == "-" }).compactMap { UInt8($0, radix: 16) }
        return parts.count == 6 ? parts : nil
    }

    nonisolated static func macText(_ mac: [UInt8]) -> String { mac.map { String(format: "%02X", $0) }.joined(separator: ":") }

    private func enqueue(_ frame: BMAPFrame) {
        stateWillChange()   // also puts a refused switch back
        guard channelOpen else { log(L("kanal hazır değil, komut gönderilmedi")); return }
        guard Self.isAllowed(frame), !authBlocked.contains(frame.key) else {
            log(String(format: L("%@ kimlik doğrulaması gerektirebilir, gönderilmedi"), frame.key.description))
            return
        }
        queue.removeAll { $0.key == frame.key && $0.op == frame.op }
        queue.append(frame)
        for bytes in expire() + next() where !link.write(bytes) { log(String(format: L("⚠︎ yazılamadı: %@"), Self.hex(bytes))) }
    }

    // MARK: Session

    private func next() -> [[UInt8]] {
        guard inFlight == nil else { return [] }
        while !queue.isEmpty {
            let f = queue.removeFirst()
            // Last check before the wire: nothing outside the allowlist ever leaves.
            guard Self.isAllowed(f), !authBlocked.contains(f.key) else {
                log(String(format: L("%@ kimlik doğrulaması gerektirebilir, gönderilmedi"), f.key.description))
                continue
            }
            inFlight = f
            sentAt = now()
            return [f.bytes]
        }
        return []
    }

    private func expire() -> [[UInt8]] {
        guard let req = inFlight, let sentAt, now().timeIntervalSince(sentAt) > Self.timeout else { return [] }
        inFlight = nil
        self.sentAt = nil
        buffer = []   // a half packet from the late reply would shift every later one
        logFailure("TIMEOUT", String(format: L("%@ yanıtsız kaldı (zaman aşımı), atlandı"), req.key.description))
        return next()
    }

    private func handle(_ f: BMAPFrame, request: BMAPFrame?) {
        if f.op == .error {
            // [bose.md "Paket"] error payload: code (1 or 2 bytes). 5 = operator not supported / auth.
            let code = f.payload.count >= 2 ? Int(f.payload[0]) << 8 | Int(f.payload[1]) : Int(f.payload.first ?? 0)
            if code == 5 {
                authBlocked.insert(f.key)
                logFailure("AUTH_REQUIRED", String(format: L("%@ kimlik doğrulaması istedi; bu oturumda tekrar gönderilmeyecek"), f.key.description))
            } else {
                logFailure("PROTOCOL_ERROR(\(code))", String(format: L("%@ hata %d döndü"), f.key.description, code))
            }
            return
        }
        switch f.key {
        case .battery:
            guard let b = boseBattery(f.payload) else { return ignore(f) }
            battery = b
            let parts = [b.main.map(percentText), b.left.map { "L " + percentText($0) }, b.right.map { "R " + percentText($0) },
                         b.caseLevel.map { L("kutu") + " " + percentText($0) }].compactMap { $0 }
            log(String(format: L("pil %@"), parts.joined(separator: " · ")))
            reportBattery(b)
        case .mode:
            if let index = f.payload.first, index <= 10 {
                modeIndex = index
                log(String(format: L("mod %@"), Self.modeTitle(index)))
            } else if f.op == .result {
                queue.append(Self.get(.mode))
            } else { ignore(f) }
        case .cnc:
            guard f.payload.count >= 3 else { return ignore(f) }
            cnc = (Int(f.payload[0]), Int(f.payload[1]), f.payload[2] & 1 != 0)
            log(String(format: L("gürültü engelleme %d/%d"), Int(f.payload[1]), Int(f.payload[0])))
        case .eq:
            guard let bands = BoseEQBand.parse(f.payload) else {
                if f.op != .get, request?.op == .setGet { queue.append(Self.get(.eq)) } else { ignore(f) }
                return
            }
            eq = bands.sorted { $0.band < $1.band }
            log("EQ " + eq.map { "\($0.title) \($0.value)" }.joined(separator: " · "))
        case .source:
            guard let s = BoseSource(f.payload) else { return ignore(f) }
            source = s
            log(String(format: L("kaynak %@"), s.title))
        case .routing:
            // [bose.md "Kaynak değiştirme"] RESULT [0x82?, MAC]: the device now playing.
            if f.payload.count >= 7 { log(String(format: L("ses yönlendirildi: %@"), Self.macText(Array(f.payload[1..<7])))) }
            queue.append(Self.get(.source))
        default:
            ignore(f)
        }
    }

    private func ignore(_ f: BMAPFrame) { log(String(format: L("anlaşılmayan yanıt %@ yok sayıldı"), Self.hex(f.bytes))) }

    nonisolated static func modeTitle(_ index: UInt8) -> String {
        switch index {
        case 0: return "Quiet"
        case 1: return "Aware"
        case 2: return "Immersion"
        case 3: return "Cinema"
        case 4: return "Home"
        default: return String(format: L("Özel %d"), Int(index) - 4)
        }
    }
}

/// Headphones tab: what the Bose adapter read, plus mode, EQ and "route audio here".
struct BoseAdapterSection: View {
    @ObservedObject var adapter: BoseAdapter
    /// This Mac's Bluetooth address, for routing.
    let hostAddress: String?

    var body: some View {
        Section {
            if let b = adapter.battery {
                LabeledContent("Pil") {
                    Text(verbatim: b.main.map(percentText) ?? [b.left, b.right, b.caseLevel].map { $0.map(percentText) ?? "–" }.joined(separator: " · "))
                        .foregroundStyle(.secondary)
                }
            }
            if let m = adapter.modeIndex {
                Picker("Mod", selection: Binding(get: { m }, set: { adapter.setMode($0) })) {
                    ForEach(Array(Set(0...4).union([Int(m)])).sorted(), id: \.self) { i in
                        Text(verbatim: BoseAdapter.modeTitle(UInt8(i))).tag(UInt8(i))
                    }
                }
                .disabled(adapter.authBlocked.contains(.mode))
            }
            if let c = adapter.cnc {
                LabeledContent("Gürültü engelleme") {
                    Text(verbatim: c.enabled ? "\(c.current)/\(c.steps)" : L("Kapalı")).foregroundStyle(.secondary)
                }
            }
            ForEach(adapter.eq) { band in
                Stepper(value: Binding(get: { band.value }, set: { adapter.setEQ(band: band.band, value: $0) }),
                        in: Swift.max(-10, band.min)...Swift.min(10, band.max)) {
                    LabeledContent(band.title) { Text(verbatim: "\(band.value)").monospacedDigit().foregroundStyle(.secondary) }
                }
                .disabled(adapter.authBlocked.contains(.eq))
            }
            if let s = adapter.source { LabeledContent("Etkin kaynak") { Text(verbatim: s.title).foregroundStyle(.secondary) } }
            if let mac = hostAddress.flatMap(BoseAdapter.macBytes), adapter.channelOpen {
                Button("Sesi bu Mac'e yönlendir") { adapter.routeAudio(toMAC: mac) }
                    .disabled(adapter.authBlocked.contains(.routing) || adapter.source?.mac == mac)
            }
            if adapter.battery == nil && adapter.modeIndex == nil && adapter.eq.isEmpty {
                Text("Henüz veri gelmedi. Kulaklık Bose kontrol kanalını açarsa burada görünür.").font(.caption).foregroundStyle(.secondary)
            }
        } header: {
            HStack { Text("Bose verisi (deneysel)"); ExperimentalBadge() }
        } footer: {
            Text("Donanımda test edilmedi. Yalnız kimlik doğrulaması gerektirmeyen komutlar gönderilir.").font(.caption).foregroundStyle(.secondary)
        }
    }
}
