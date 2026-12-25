// Source:  [FBC] freebuds-client, rev c687739, docs/PROTOCOL.md, MIT licence, read 25.11.2026.
//          Summarised in docs/protocols/huawei.md (sections quoted as [FBC] §n below). Only the
//          author's own FreeBuds Pro 5 observations and the frame / CRC description were used; the
//          channel list and the 0x0107 request pattern are excluded (their origin is a GPL project).
//          No code was copied.
// Scope:   FreeBuds Pro 5 only - the one model the source verified. Other FreeBuds / FreeClip models
//          have no source (huawei.md "Diğer markalar") and stay on the generic layer.
// Status:  EXPERIMENTAL - not tested on real Huawei earbuds. Read-only in the app: battery and ANC
//          state are asked on connect and their raw TLVs are logged. [FBC] names no TLV types, so no
//          battery is shown from them; the battery display stays macOS's. The ANC set command exists
//          for later work and is not reachable from the UI. A request that is not answered in time is
//          dropped; three in a row close the channel (VendorSessionAdapter).
// Session: [FBC] §1 - the earbuds serve one SPP session at a time (phone and PC never together).
//          The app opens at most one channel per device, never retries a refused open, and frees the
//          session as soon as the device or the adapter goes away.
import SwiftUI
@preconcurrency import IOBluetooth

/// One TLV inside a Huawei frame ([FBC] §2-3): type (1), length (1), value.
struct HuaweiTLV: Equatable {
    var type: UInt8
    var value: [UInt8]
}

/// One Huawei SPP frame ([FBC] §2-3): 5A, length (u16 BE), 00, command (u16 BE), TLVs, CRC16/XMODEM (BE).
/// Assumptions (not stated in the note, unverified): the length counts 00, the command and the TLVs;
/// the CRC covers everything from 5A up to the last TLV byte.
struct HuaweiFrame: Equatable {
    var command: UInt16
    var tlvs: [HuaweiTLV] = []

    static let magic: UInt8 = 0x5A                    // [FBC] §2
    static let headerLength = 3                       // 5A, length (2)
    static let crcLength = 2                          // [FBC] §3

    enum Command {
        static let battery: UInt16 = 0x0108           // [FBC] §4: pil
        static let ancState: UInt16 = 0x2B2A          // [FBC] §4: ANC oku / bildirim
        static let setANC: UInt16 = 0x2B04            // [FBC] §4: ANC ayarla
        static let batteryNotification: UInt16 = 0x0127   // [FBC] §4: pil bildirimi (tanımsız, yalnız günlük)
    }

    var body: [UInt8] {
        [0x00] + Self.be(command) + tlvs.flatMap { [$0.type, UInt8($0.value.count)] + $0.value }
    }

    /// Nil when a TLV value is longer than one length byte can say.
    var bytes: [UInt8]? {
        guard tlvs.allSatisfy({ $0.value.count <= 0xFF }), body.count <= Int(UInt16.max) else { return nil }
        let head = [Self.magic] + Self.be(UInt16(body.count)) + body
        return head + Self.be(Self.crc16(head))
    }

    /// [FBC] §3: CRC16/XMODEM, poly 0x1021, init 0x0000, no reflection, no final xor.
    static func crc16(_ bytes: [UInt8]) -> UInt16 {
        var crc: UInt16 = 0
        for byte in bytes {
            crc ^= UInt16(byte) << 8
            for _ in 0..<8 { crc = crc & 0x8000 != 0 ? (crc << 1) ^ 0x1021 : crc << 1 }
        }
        return crc
    }

    enum ParseIssue: Equatable { case badCRC, badTLV }

    /// Takes every complete frame off the front of `buffer`. Garbage before a 5A is skipped; a frame
    /// with a wrong CRC or broken TLVs is dropped (reported in `issues`) and the search goes on after
    /// its 5A, so a false start inside garbage cannot swallow the next good frame.
    static func parseMany(_ buffer: inout [UInt8], issues: inout [ParseIssue]) -> [HuaweiFrame] {
        var out: [HuaweiFrame] = []
        var i = 0
        while buffer.count - i >= headerLength {
            guard buffer[i] == magic else { i += 1; continue }
            let length = Int(buffer[i + 1]) << 8 | Int(buffer[i + 2])
            guard length >= 3 else { i += 1; continue }
            let end = i + headerLength + length + crcLength
            guard buffer.count >= end else { break }
            let head = Array(buffer[i..<(end - crcLength)])
            let crc = UInt16(buffer[end - 2]) << 8 | UInt16(buffer[end - 1])
            guard crc16(head) == crc else { issues.append(.badCRC); i += 1; continue }
            let body = Array(head.dropFirst(headerLength))
            guard body[0] == 0x00, let tlvs = parseTLVs(Array(body.dropFirst(3))) else { issues.append(.badTLV); i = end; continue }
            out.append(HuaweiFrame(command: UInt16(body[1]) << 8 | UInt16(body[2]), tlvs: tlvs))
            i = end
        }
        while i < buffer.count, buffer[i] != magic { i += 1 }
        buffer.removeFirst(i)
        return out
    }

    static func parseTLVs(_ bytes: [UInt8]) -> [HuaweiTLV]? {
        var out: [HuaweiTLV] = []
        var i = 0
        while i < bytes.count {
            guard i + 2 <= bytes.count else { return nil }
            let n = Int(bytes[i + 1])
            guard i + 2 + n <= bytes.count else { return nil }
            out.append(HuaweiTLV(type: bytes[i], value: Array(bytes[(i + 2)..<(i + 2 + n)])))
            i += 2 + n
        }
        return out
    }

    private static func be(_ v: UInt16) -> [UInt8] { [UInt8(v >> 8), UInt8(v & 0xFF)] }
}

/// [FBC] §1: one SPP session per device. Holds which link owns each address (weakly, so an adapter
/// that vanished without cleaning up cannot block the device forever).
@MainActor
enum HuaweiSPPSessions {
    private final class Owner { weak var link: RFCOMMLink?; init(_ l: RFCOMMLink) { link = l } }
    private static var owners: [String: Owner] = [:]

    /// True when `link` may open the device's SPP channel (nobody else holds it).
    static func claim(_ address: String, by link: RFCOMMLink) -> Bool {
        let key = DeviceIdentity.normalizedAddress(address)
        if let current = owners[key]?.link, current !== link { return false }
        owners[key] = Owner(link)
        return true
    }

    static func release(_ address: String, by link: RFCOMMLink) {
        let key = DeviceIdentity.normalizedAddress(address)
        guard let owner = owners[key], owner.link == nil || owner.link === link else { return }
        owners[key] = nil
    }

    static func isHeld(_ address: String) -> Bool { owners[DeviceIdentity.normalizedAddress(address)]?.link != nil }

    /// Tests only.
    static func reset() { owners = [:] }
}

/// Huawei FreeBuds Pro 5 (SPP control channel).
@MainActor
final class HuaweiAdapter: VendorSessionAdapter {
    override class var kind: AdapterKind { .huawei }
    override class var serviceUUID: String { "00001101-0000-1000-8000-00805F9B34FB" }   // [FBC] §1: SPP
    override class var label: String { "Huawei" }

    /// SPP is everywhere, so the name decides; the UUID only raises the score. Only the FreeBuds Pro 5
    /// has a source ([FBC] donanım doğrulaması); the name must not continue with another digit.
    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard ExperimentalAdapters.ownSwitchAllows(kind), id.isAudio, isFreeBudsPro5(id.name) else { return 0 }
        return id.serviceUUIDs.contains(serviceUUID) ? 60 : 55
    }

    static func isFreeBudsPro5(_ name: String) -> Bool {
        let n = name.uppercased()
        guard let r = n.range(of: "FREEBUDS PRO 5") else { return false }
        return n[r.upperBound...].first.map { !$0.isNumber } ?? true
    }

    required convenience init(device: BluetoothDeviceHandle, identity: DeviceIdentity, host: AdapterHost) {
        self.init(device: device, identity: identity, host: host,
                  makeBasic: { GenericBluetoothAdapter(device: device, identity: identity, host: $0, battery: MacBattery(name: identity.name)) },
                  openChannel: HuaweiAdapter.singleSession { device, link in
                      if let d = device as? IOBluetoothDevice { link.connect(to: d) }
                  })
    }

    /// Wraps a channel opener so it runs only while nobody else holds the device's SPP session ([FBC] §1).
    static func singleSession(_ open: @escaping (BluetoothDeviceHandle, RFCOMMLink) -> Void) -> (BluetoothDeviceHandle, RFCOMMLink) -> Void {
        return { device, link in
            guard HuaweiSPPSessions.claim(device.address, by: link) else {
                link.onEvent?(.log(L("başka bir SPP oturumu açık; kanal açılmıyor, temel kontroller sürüyor")))
                return
            }
            open(device, link)
        }
    }

    static let startRequests: [HuaweiFrame] = [
        HuaweiFrame(command: HuaweiFrame.Command.battery),    // [FBC] §4: 0x0108 pil (TLV'siz istek)
        HuaweiFrame(command: HuaweiFrame.Command.ancState),   // [FBC] §4: 0x2B2A ANC oku (TLV'siz istek)
    ]

    private var buffer: [UInt8] = []
    private var queue: [HuaweiFrame] = []
    private(set) var inFlight: HuaweiFrame?
    private(set) var droppedFrames = 0

    override func channelDidOpen() -> [[UInt8]] {
        buffer = []
        inFlight = nil
        queue = Self.startRequests
        return next()
    }

    override func vendorRefresh() -> [[UInt8]] {
        let get = HuaweiFrame(command: HuaweiFrame.Command.battery)
        guard inFlight != get, !queue.contains(get) else { return [] }
        queue.append(get)
        return next()
    }

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        buffer += bytes
        var issues: [HuaweiFrame.ParseIssue] = []
        let frames = HuaweiFrame.parseMany(&buffer, issues: &issues)
        if !issues.isEmpty {
            droppedFrames += issues.count
            logFailure("PARSE", String(format: L("%d bozuk çerçeve atlandı"), issues.count))
        }
        var out: [[UInt8]] = []
        for frame in noted(frames, { $0.bytes }) {
            if frame.command == HuaweiFrame.Command.batteryNotification {
                log(String(format: L("pil bildirimi alındı (%d TLV; anlamı belgelenmemiş)"), frame.tlvs.count))
                continue
            }
            let answered = inFlight?.command == frame.command
            handle(frame)
            if answered {
                inFlight = nil
                replyReceived()
                out += next()
            }
        }
        return out
    }

    /// Assumption (unverified): the mode goes in TLV type 1, one byte. [FBC] §4 names the command only.
    static func setANC(mode: UInt8) -> HuaweiFrame {
        HuaweiFrame(command: HuaweiFrame.Command.setANC, tlvs: [HuaweiTLV(type: 1, value: [mode])])   // [FBC] §4: 0x2B04
    }

    override func requestTimedOut() -> [[UInt8]] {
        inFlight = nil
        return next()
    }

    override func sessionEnded() {
        inFlight = nil
        queue = []
    }

    // MARK: Single SPP session ([FBC] §1)

    override func handleLink(_ event: RFCOMMLink.Event) {
        if case .closed = event { releaseSession() }
        super.handleLink(event)
    }

    override func disconnect() { super.disconnect(); releaseSession() }
    override func deactivate() { super.deactivate(); releaseSession() }
    override func connectionLost() { super.connectionLost(); releaseSession() }

    override func adapter(_ adapter: HeadphoneAdapter, didChange state: HeadphoneController.ConnectionState) {
        super.adapter(adapter, didChange: state)
        if case .disconnected = state { releaseSession() }
    }

    private func releaseSession() {
        HuaweiSPPSessions.release(identity.address, by: link)
    }

    // MARK: Frames

    private func next() -> [[UInt8]] {
        guard inFlight == nil, !queue.isEmpty else { return [] }
        let frame = queue.removeFirst()
        guard let bytes = frame.bytes else { return next() }
        inFlight = frame
        awaitReply()
        return [bytes]
    }

    private func handle(_ f: HuaweiFrame) {
        switch f.command {
        case HuaweiFrame.Command.battery:
            // [FBC] §4 names the command but no TLV types: the reply is logged raw and never shown
            // as a battery level (the display keeps macOS's numbers).
            log(String(format: L("pil yanıtı %@ (TLV türleri belgelenmemiş; pil macOS'tan gösteriliyor)"), Self.raw(f)))
        case HuaweiFrame.Command.ancState:
            // [FBC] §4: three ANC modes; their byte values are not given, so only the raw value is logged.
            log(String(format: L("ANC durumu %@"), Self.raw(f)))
        default:
            break   // unknown command: the generic layer keeps working
        }
    }

    private static func raw(_ f: HuaweiFrame) -> String {
        let s = f.tlvs.map { String(format: "%02X:%@", $0.type, hex($0.value)) }.joined(separator: " ")
        return s.isEmpty ? "-" : s
    }
}

// MARK: - Shared by the brand adapters Huawei, Technics, JBL and Samsung
// Kept in this file so that the brand work stays inside the brand adapter files.

// MARK: Own switch, OFF by default

extension ExperimentalAdapters {
    /// The brand adapters have their own switch in Settings > Brands > "Deneysel marka adaptörleri",
    /// OFF until the user turns it on. `isEnabled(_:)` falls back to the old single switch for an
    /// unset one (right for Fast Pair and Sennheiser), so the brand adapters' matchScore says no then.
    static func ownSwitchAllows(_ kind: AdapterKind) -> Bool {
        UserDefaults.standard.object(forKey: "\(defaultsKey).\(kind.rawValue)") != nil || !isEnabled
    }

    /// What the brand switch shows, and whether the registry picks the adapter.
    static func brandSwitchIsOn(_ kind: AdapterKind) -> Bool { isEnabled(kind) && ownSwitchAllows(kind) }
}

// MARK: Reply timer and fallback to macOS's battery

/// Experimental adapters that ask the headphones something and wait for the answer (Huawei,
/// Technics) or that report a battery of their own (also Samsung). On top of `VendorLayerAdapter`:
/// - a reply timer: a request that is not answered in `responseTimeout` is dropped and the next one
///   goes out; after `maxMissedReplies` silent requests in a row the vendor channel is closed and the
///   generic layer carries on alone;
/// - when the vendor layer ends (channel closed, timeout, disconnect, another adapter took over) the
///   battery it reported is withdrawn, so the display goes back to macOS's numbers.
@MainActor
class VendorSessionAdapter: VendorLayerAdapter {
    class var responseTimeout: TimeInterval { 5 }
    class var maxMissedReplies: Int { 3 }

    /// Delayed work (tests pass a manual clock).
    var schedule: (TimeInterval, @escaping @MainActor () -> Void) -> Void = GenericBluetoothAdapter.mainQueue
    private var timer = 0
    private(set) var missedReplies = 0
    /// True after the headphones stopped answering; cleared when the channel opens again.
    private(set) var gaveUp = false

    // MARK: Subclass API

    /// Call when a request went in flight.
    func awaitReply() {
        timer &+= 1
        let mine = timer
        schedule(Self.responseTimeout) { [weak self] in
            guard let self, self.timer == mine, self.channelOpen else { return }
            self.replyMissed()
        }
    }

    /// Call when the request in flight was answered.
    func replyReceived() {
        timer &+= 1
        missedReplies = 0
    }

    /// The request in flight was not answered: forget it and return what to send next.
    func requestTimedOut() -> [[UInt8]] { [] }
    /// The vendor session is over: drop the queue and the request in flight.
    func sessionEnded() {}

    // MARK: Timeout

    private func replyMissed() {
        missedReplies += 1
        guard missedReplies < Self.maxMissedReplies else {
            gaveUp = true
            logFailure("TIMEOUT", String(format: L("%d istek yanıtsız kaldı; marka kanalı kapatılıyor, temel kontroller sürüyor"), missedReplies))
            link.close()   // RFCOMMLink.close() does not report .closed itself
            handleLink(.closed(L("yanıt yok")))
            return
        }
        logFailure("TIMEOUT", String(format: L("yanıt gelmedi (%.0f sn); sıradaki istek"), Self.responseTimeout))
        for frame in requestTimedOut() where !link.write(frame) {
            log(String(format: L("⚠︎ yazılamadı: %@"), Self.hex(frame)))
        }
    }

    // MARK: End of the vendor layer

    override func handleLink(_ event: RFCOMMLink.Event) {
        if case .opened = event { gaveUp = false; missedReplies = 0 }
        super.handleLink(event)
        if case .closed = event { vendorLayerEnded() }
    }

    override func disconnect() { super.disconnect(); vendorLayerEnded() }
    override func deactivate() { super.deactivate(); vendorLayerEnded() }
    override func connectionLost() { super.connectionLost(); vendorLayerEnded() }

    override func adapter(_ adapter: HeadphoneAdapter, didChange state: HeadphoneController.ConnectionState) {
        super.adapter(adapter, didChange: state)
        if case .disconnected = state { vendorLayerEnded() }
    }

    private func vendorLayerEnded() {
        timer &+= 1
        sessionEnded()
        // An empty vendor battery makes the merged value macOS's again.
        if let v = vendorBattery, !v.isEmpty { reportBattery(BatteryLevels()) }
    }
}

// MARK: Settings > Brands > "Deneysel marka adaptörleri" (one switch per brand, "Deneysel" badge)

struct ExperimentalBrandAdaptersSection: View {
    var body: some View {
        Section {
            ForEach([AdapterKind.huawei, .technics, .jbl, .cmf, .redmi, .qcy, .realme, .samsung], id: \.rawValue) { ExperimentalBrandToggle(kind: $0) }
        } header: {
            HStack(spacing: 6) {
                Text("Deneysel marka adaptörleri")
                SupportBadgeView(badge: .experimental)
            }
        } footer: {
            Text("Her biri ayrı açılır, varsayılan kapalıdır. Kulaklık beklenmeyen bir yanıt verirse ya da yanıt vermezse temel kontroller (bağlantı, çalma, macOS pili) sürer.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

private struct ExperimentalBrandToggle: View {
    let kind: AdapterKind
    @AppStorage private var enabled: Bool

    init(kind: AdapterKind) {
        self.kind = kind
        _enabled = AppStorage(wrappedValue: ExperimentalAdapters.brandSwitchIsOn(kind),
                              "\(ExperimentalAdapters.defaultsKey).\(kind.rawValue)")
    }

    var body: some View {
        Toggle(isOn: $enabled) {
            VStack(alignment: .leading) {
                HStack(spacing: 6) {
                    Text(title)
                    SupportBadgeView(badge: .experimental)
                }
                Text(caption).font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var title: LocalizedStringKey {
        switch kind {
        case .huawei: return "Huawei FreeBuds Pro 5 verisini oku (deneysel)"
        case .technics: return "Technics verisini oku (deneysel)"
        case .jbl: return "JBL LIVE 770NC, Tune 770NC ve Tune 670NC: oku ve kontrol et (deneysel)"
        case .cmf: return "CMF Buds Pro 2: oku ve kontrol et (deneysel)"
        case .redmi: return "REDMI Buds 8 Pro: gürültü modu (deneysel)"
        case .qcy: return "QCY MeloBuds Pro: oku ve kontrol et (deneysel)"
        case .realme: return "realme Buds Air7 Pro: oku ve kontrol et (deneysel)"
        default: return "Samsung Galaxy Buds pilini oku (deneysel)"
        }
    }

    private var caption: LocalizedStringKey {
        switch kind {
        case .huawei:
            return "Yalnız FreeBuds Pro 5: pil ve ANC yanıtlarını günlüğe yazar, pil macOS'tan gösterilir. Telefonla aynı anda tek oturum açılır. Donanımda test edilmedi."
        case .technics:
            return "EAH-AZ100'den pil, gürültü modu ve çoklu bağlantı durumunu okumayı dener. Donanımda test edilmedi."
        case .jbl:
            return "LIVE 770NC: pil, gürültü modu, ekolayzer ve dört ayar. Tune modelleri: gürültü modu, Tune 670NC'de ayrıca ses sınırlayıcı. Donanımda test edilmedi."
        case .cmf:
            return "Pil, gürültü modu ve ekolayzeri okur, modu ve ekolayzeri değiştirmeyi dener. Donanımda test edilmedi."
        case .redmi:
            return "Gürültü modunu değiştirmeyi dener. Telefon bağlıyken kanal açılmayabilir. Donanımda test edilmedi."
        case .qcy:
            return "Pil, gürültü modu, takma algılama ve oyun modunu okur, son üçünü değiştirmeyi dener. Donanımda test edilmedi."
        case .realme:
            return "Pil, gürültü modu ve dört ayarı okur, modu ve ayarları değiştirmeyi dener. Donanımda test edilmedi."
        default:
            return "Yalnız eski kuşak (Galaxy Buds, Buds+, Buds Live, Buds Pro): kulaklığın kendiliğinden gönderdiği pil bilgisini dinler. Donanımda test edilmedi."
        }
    }
}
