// Sources: github.com/skurtz97/momentum-anc docs/protocol.md (commit cc9d4a1, Nov 2026), MIT licence.
//          Verbatim captures from the author's own MOMENTUM 4 (firmware 3.38.3) over RFCOMM.
//          github.com/DanSmith888/omarchy-momentum4 PROTOCOL.md (commit 3710f15, Sep 2026), MIT licence.
//          Found by observation against a MOMENTUM 4 on firmware 3.38.3.
//          Only protocol facts were taken (frame layout, vendor ID, command numbers, payload meaning)
//          and only rows both projects present as observed on the device; no code was copied. Rows
//          that skurtz97 lists from a third-party APK analysis (notification feature IDs, the
//          "documented but not implemented" table) are NOT used. Details:
//          docs/protocols/sennheiser.md.
// Status:  EXPERIMENTAL - not tested on real Sennheiser headphones. Battery, model, firmware, ANC,
//          noise-control modes, bass boost and the 5-band EQ are read on connect (battery again on
//          every status refresh). Since 1.6 ANC, the three noise-control modes, bass boost and
//          the EQ bands can be changed from the Sennheiser section; every write is re-read. Only the
//          commands in `isAllowed` ever reach the headphones (D: some 0x06xx commands reset the
//          headset or drop the link). One request is in flight at a time; a timer gives it up after
//          `timeout` seconds even on a silent link. A command that timed out is marked stale: its late
//          replies are dropped, and it is not sent again until a different read has been answered
//          (replies come in order, so that answer proves the late one is not coming). EQ band replies
//          do not name the band, so without this a late reply would land on the next band.
import Foundation
import SwiftUI

/// One Sennheiser control frame: FF 03, payload length (u16 BE), vendor (u16 BE), command (u16 BE), payload.
/// Responses carry `command | 0x0100`, errors `command | 0x0180`, unsolicited notifications `command | 0x0080`.
struct GaiaFrame: Equatable {
    var vendor: UInt16 = GaiaFrame.sennheiser
    var command: UInt16
    var payload: [UInt8] = []

    static let magic: [UInt8] = [0xFF, 0x03]
    static let sennheiser: UInt16 = 0x0495
    static let headerLength = 8
    static let responseBit: UInt16 = 0x0100
    static let notificationBit: UInt16 = 0x0080
    static let errorBits: UInt16 = 0x0180
    /// Longest payload the parser waits for. The longest known reply is the model name (13 bytes);
    /// a bigger length is a false FF 03 inside other data, so it is skipped instead of stalling.
    static let maxPayload = 255

    enum Command {
        static let getBattery: UInt16 = 0x0603
        static let getNoiseModes: UInt16 = 0x1A01
        static let setNoiseMode: UInt16 = 0x1A00
        static let setANC: UInt16 = 0x1A04
        static let getANC: UInt16 = 0x1A05
        static let setBassBoost: UInt16 = 0x1008
        static let getBassBoost: UInt16 = 0x1009
        static let getFirmware: UInt16 = 0x1201
        static let getModel: UInt16 = 0x1206
        static let getEQRange: UInt16 = 0x1000
        static let setEQBand: UInt16 = 0x1001
        static let getEQBand: UInt16 = 0x1002
    }

    var bytes: [UInt8] {
        Self.magic + Self.be(UInt16(payload.count)) + Self.be(vendor) + Self.be(command) + payload
    }

    var isError: Bool { command & Self.errorBits == Self.errorBits }
    var isResponse: Bool { command & Self.errorBits == Self.responseBit }
    var isNotification: Bool { command & Self.errorBits == Self.notificationBit }
    /// The request this response or error belongs to.
    var requestCommand: UInt16 { command & ~Self.errorBits }

    /// Takes every complete frame off the front of `buffer`, skipping bytes until the next FF 03.
    static func parseMany(_ buffer: inout [UInt8]) -> [GaiaFrame] {
        var out: [GaiaFrame] = []
        var i = 0
        while buffer.count - i >= headerLength {
            guard buffer[i] == magic[0], buffer[i + 1] == magic[1] else { i += 1; continue }
            let length = Int(buffer[i + 2]) << 8 | Int(buffer[i + 3])
            guard length <= maxPayload else { i += 1; continue }
            guard buffer.count - i >= headerLength + length else { break }
            let start = i + headerLength
            out.append(GaiaFrame(vendor: UInt16(buffer[i + 4]) << 8 | UInt16(buffer[i + 5]),
                                 command: UInt16(buffer[i + 6]) << 8 | UInt16(buffer[i + 7]),
                                 payload: Array(buffer[start..<start + length])))
            i = start + length
        }
        // Keep a possible start of the next frame; drop garbage before it.
        while i < buffer.count, buffer[i] != magic[0] { i += 1 }
        buffer.removeFirst(i)
        return out
    }

    private static func be(_ v: UInt16) -> [UInt8] { [UInt8(v >> 8), UInt8(v & 0xFF)] }
}

/// Reply to 0x1A01: three (mode, state) pairs. Mode 1 = anti-wind (0 off, 1 max, 2 auto),
/// 2 = transparency (0/1), 3 = adaptive ANC (0/1).
struct SennheiserNoiseModes: Equatable {
    enum AntiWind: UInt8 { case off = 0, max = 1, auto = 2 }
    var antiWind: AntiWind?
    var transparency: Bool?
    var adaptive: Bool?

    init(antiWind: AntiWind? = nil, transparency: Bool? = nil, adaptive: Bool? = nil) {
        self.antiWind = antiWind
        self.transparency = transparency
        self.adaptive = adaptive
    }

    /// The full three-pair table for 0x1A00; nil until all three modes are known.
    /// D reports partial writes rejected, S accepts them; the full table suits both.
    var payload: [UInt8]? {
        guard let antiWind, let transparency, let adaptive else { return nil }
        return [1, antiWind.rawValue, 2, transparency ? 1 : 0, 3, adaptive ? 1 : 0]
    }

    /// Nil when the payload is not a list of pairs; unknown modes and values are skipped.
    init?(payload: [UInt8]) {
        guard !payload.isEmpty, payload.count % 2 == 0 else { return nil }
        for i in stride(from: 0, to: payload.count, by: 2) {
            let state = payload[i + 1]
            switch payload[i] {
            case 1: antiWind = AntiWind(rawValue: state)
            case 2 where state <= 1: transparency = state == 1
            case 3 where state <= 1: adaptive = state == 1
            default: break
            }
        }
    }
}

/// Reply to 0x1000: band count and the gain limits in dB x 10 (S capture: 05 C4 3C 00 00 = 5 bands, -60...+60).
struct SennheiserEQRange: Equatable {
    var bands: Int
    var min: Int
    var max: Int

    /// Both sources index bands 0-4; D: band 5 and up answers "out of range".
    static let maxBands = 5
    static let fallback = SennheiserEQRange(bands: maxBands, min: -60, max: 60)

    init(bands: Int, min: Int, max: Int) {
        self.bands = bands
        self.min = min
        self.max = max
    }

    /// Nil for anything that does not look like a small symmetric dB x 10 range.
    init?(payload: [UInt8]) {
        guard payload.count >= 3, (1...Self.maxBands).contains(Int(payload[0])) else { return nil }
        let lo = Int(Int8(bitPattern: payload[1])), hi = Int(Int8(bitPattern: payload[2]))
        guard (-120...(-10)).contains(lo), (10...120).contains(hi) else { return nil }
        self.init(bands: Int(payload[0]), min: lo, max: hi)
    }
}

/// Sennheiser MOMENTUM 4 (and other models that advertise the same control service).
@MainActor
final class SennheiserAdapter: VendorLayerAdapter {
    override class var kind: AdapterKind { .sennheiser }
    override class var serviceUUID: String { "A2129FF3-081B-4C45-8AFE-469D9C4842EC" }
    override class var label: String { "Sennheiser" }

    /// A reply that has not come after this long is given up, so the queue keeps moving. Replies carry
    /// no request ID (EQ band replies not even the band), so the command is then marked stale until
    /// another request is answered (see `staleCommands`).
    static let timeout: TimeInterval = 3

    /// The control UUID is not in the EIR data, so the name is a fallback.
    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard id.isAudio else { return 0 }
        if id.serviceUUIDs.contains(serviceUUID) { return 60 }
        return id.name.uppercased().contains("MOMENTUM 4") ? 55 : 0
    }

    /// The only frames this adapter may send: the reads and writes both sources observed on the
    /// device, with payloads in their documented ranges. Everything else (notably the 0x06xx
    /// device commands other than the battery read, which D reports resetting the headset) is dropped.
    static func isAllowed(_ f: GaiaFrame, eqRange: SennheiserEQRange? = nil) -> Bool {
        guard f.vendor == GaiaFrame.sennheiser else { return false }
        typealias C = GaiaFrame.Command
        let p = f.payload
        let range = eqRange ?? .fallback
        switch f.command {
        case C.getBattery, C.getModel, C.getFirmware, C.getANC, C.getNoiseModes, C.getBassBoost, C.getEQRange:
            return p.isEmpty
        case C.getEQBand:
            return p.count == 1 && Int(p[0]) < range.bands
        case C.setANC, C.setBassBoost:
            return p.count == 1 && p[0] <= 1
        case C.setEQBand:   // [band, gain]; the band-only reset form is not used
            return p.count == 2 && Int(p[0]) < range.bands && (range.min...range.max).contains(Int(Int8(bitPattern: p[1])))
        case C.setNoiseMode:
            return p.count == 6 && p[0] == 1 && p[1] <= 2 && p[2] == 2 && p[3] <= 1 && p[4] == 3 && p[5] <= 1
        default:
            return false
        }
    }

    var now: () -> Date = Date.init

    private var buffer: [UInt8] = []
    /// Requests waiting to be sent; one is in flight at a time (EQ band replies carry no band
    /// number, so they can only be matched in order).
    private var queue: [GaiaFrame] = []
    private(set) var inFlight: GaiaFrame?
    private var sentAt: Date?
    /// Commands that timed out with no answer since. Their replies are dropped, and the same command is
    /// not sent again until some request has been answered: replies come in order, so that answer
    /// proves every late reply before it has come and gone. Time cannot prove it, any window can be
    /// outlasted.
    private(set) var staleCommands: Set<UInt16> = []
    var queuedCommands: [UInt16] { queue.map(\.command) }
    /// Reads that may go first as a barrier when a stale command is next: one plain value each, so a
    /// late reply to them cannot land anywhere wrong. Never the EQ range read, whose reply queues reads.
    private static let barriers = [GaiaFrame.Command.getBattery, GaiaFrame.Command.getFirmware, GaiaFrame.Command.getModel]
    private(set) var battery: Int?
    private(set) var model: String?
    private(set) var firmware: String?
    private(set) var ancOn: Bool?
    private(set) var noiseModes: SennheiserNoiseModes?
    private(set) var bassBoost: Bool?
    private(set) var eqRange: SennheiserEQRange?
    /// Gain per band in dB x 10; nil until read.
    private(set) var eq: [Int?] = []
    /// The last change was refused, unanswered, or read back with another value.
    private(set) var changeNotApplied = false
    /// Per read frame: does the value just read match what the user asked for?
    private var checks: [(read: GaiaFrame, write: GaiaFrame, holds: (SennheiserAdapter) -> Bool)] = []

    static let startRequests: [GaiaFrame] = [
        GaiaFrame(command: GaiaFrame.Command.getModel),
        GaiaFrame(command: GaiaFrame.Command.getFirmware),
        GaiaFrame(command: GaiaFrame.Command.getBattery),
        GaiaFrame(command: GaiaFrame.Command.getANC),
        GaiaFrame(command: GaiaFrame.Command.getNoiseModes),
        GaiaFrame(command: GaiaFrame.Command.getBassBoost),
        GaiaFrame(command: GaiaFrame.Command.getEQRange),   // its reply queues one read per band
    ]

    override func channelDidOpen() -> [[UInt8]] {
        buffer = []
        inFlight = nil
        sentAt = nil
        eqRange = nil
        eq = []
        checks = []
        changeNotApplied = false
        staleCommands = []
        queue = Self.startRequests
        return nextAndRearm()
    }

    /// Model and firmware stay: they belong to the headphones, not to the connection.
    override func vendorChannelEnded() {
        battery = nil
        ancOn = nil
        noiseModes = nil
        bassBoost = nil
        eqRange = nil
        eq = []
        changeNotApplied = false
        withdrawBattery()
    }

    /// No notifications are registered, so the battery is polled.
    override func vendorRefresh() -> [[UInt8]] {
        var out = expire()
        let get = GaiaFrame(command: GaiaFrame.Command.getBattery)
        if inFlight?.command != get.command, !queue.contains(get) { queue.append(get) }
        out += nextAndRearm()
        return out
    }

    /// The reply in flight ran out (also on a silent link, between status refreshes).
    override func vendorTimerFired() -> [[UInt8]] { expire() + nextAndRearm() }

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        var out = expire()
        buffer += bytes
        for frame in noted(GaiaFrame.parseMany(&buffer), { $0.bytes }) where frame.vendor == GaiaFrame.sennheiser {
            guard let req = inFlight, frame.requestCommand == req.command, frame.isResponse || frame.isError else {
                if frame.isResponse || frame.isError, staleCommands.contains(frame.requestCommand) {
                    log(String(format: L("0x%04X geç yanıtı yok sayıldı"), frame.requestCommand))
                }
                continue   // notifications and stray replies: nothing was asked
            }
            inFlight = nil
            sentAt = nil
            staleCommands.removeAll()   // in order: every late reply sent before this one has come
            handle(frame, request: req)
            check(req, failed: frame.isError)
            out += next()
        }
        out += nextAndRearm()
        return out
    }

    // MARK: Writes (Sennheiser section); each one is followed by a read of the same value.

    func setANC(_ on: Bool) {
        change(Self.setANC(on), read: GaiaFrame(command: GaiaFrame.Command.getANC)) { $0.ancOn == on }
    }

    func setBassBoost(_ on: Bool) {
        change(Self.setBassBoost(on), read: GaiaFrame(command: GaiaFrame.Command.getBassBoost)) { $0.bassBoost == on }
    }

    func setTransparency(_ on: Bool) { setNoiseModes({ $0.transparency = on }) { $0.noiseModes?.transparency == on } }
    func setAdaptive(_ on: Bool) { setNoiseModes({ $0.adaptive = on }) { $0.noiseModes?.adaptive == on } }
    func setAntiWind(_ w: SennheiserNoiseModes.AntiWind) { setNoiseModes({ $0.antiWind = w }) { $0.noiseModes?.antiWind == w } }

    /// Gain in dB x 10, clamped to the range the headphones reported.
    func setEQ(band: Int, gain: Int) {
        let range = eqRange ?? .fallback
        guard (0..<range.bands).contains(band) else { log(String(format: L("EQ bandı %d yok, gönderilmedi"), band)); return }
        let gain = Swift.min(range.max, Swift.max(range.min, gain))
        change(Self.setEQBand(UInt8(band), gain: gain), read: Self.getEQBand(UInt8(band))) {
            $0.eq.indices.contains(band) && $0.eq[band] == gain
        }
    }

    static func setANC(_ on: Bool) -> GaiaFrame { GaiaFrame(command: GaiaFrame.Command.setANC, payload: [on ? 1 : 0]) }
    static func setBassBoost(_ on: Bool) -> GaiaFrame { GaiaFrame(command: GaiaFrame.Command.setBassBoost, payload: [on ? 1 : 0]) }
    /// The full three-pair table (see `SennheiserNoiseModes.payload`).
    static func setNoiseModes(_ modes: SennheiserNoiseModes) -> GaiaFrame? {
        modes.payload.map { GaiaFrame(command: GaiaFrame.Command.setNoiseMode, payload: $0) }
    }
    static func setEQBand(_ band: UInt8, gain: Int) -> GaiaFrame {
        GaiaFrame(command: GaiaFrame.Command.setEQBand, payload: [band, UInt8(bitPattern: Int8(clamping: gain))])
    }
    static func getEQBand(_ band: UInt8) -> GaiaFrame { GaiaFrame(command: GaiaFrame.Command.getEQBand, payload: [band]) }

    /// The value a change still under way asks for; the next step starts there, not from the last value read.
    func eqTarget(_ band: Int) -> Int? {
        guard let write = checks.last(where: { $0.read == Self.getEQBand(UInt8(band)) })?.write, write.payload.count == 2 else { return nil }
        return Int(Int8(bitPattern: write.payload[1]))
    }

    private var noiseModesTarget: SennheiserNoiseModes? {
        checks.last { $0.read.command == GaiaFrame.Command.getNoiseModes }.flatMap { SennheiserNoiseModes(payload: $0.write.payload) }
    }

    /// Read-modify-write on the last 0x1A01 reply (or the change still under way), so the other two modes keep their state.
    private func setNoiseModes(_ edit: (inout SennheiserNoiseModes) -> Void, holds: @escaping (SennheiserAdapter) -> Bool) {
        guard var modes = noiseModesTarget ?? noiseModes, modes.payload != nil else {
            log(L("gürültü modları henüz okunmadı, komut gönderilmedi"))
            return
        }
        edit(&modes)
        guard let frame = Self.setNoiseModes(modes) else { return }
        change(frame, read: GaiaFrame(command: GaiaFrame.Command.getNoiseModes), holds: holds)
    }

    /// A write, then the read that shows whether the headphones took it.
    private func change(_ write: GaiaFrame, read: GaiaFrame, holds: @escaping (SennheiserAdapter) -> Bool) {
        stateWillChange()   // also puts a refused switch back
        if channelOpen {
            changeNotApplied = false
            checks.removeAll { $0.read == read }
            checks.append((read, write, holds))
        }
        enqueue(write)
        enqueue(read)
    }

    /// `answered`: the request that just got a reply, an error or no reply at all (`failed`).
    private func check(_ answered: GaiaFrame, failed: Bool) {
        guard let i = checks.firstIndex(where: { $0.read == answered || $0.write == answered }) else { return }
        // A newer value for the same setting is still waiting to be written: its own read decides.
        guard !queue.contains(checks[i].write) else { return }
        guard failed || checks[i].read == answered else { return }
        if failed || !checks[i].holds(self) {
            changeNotApplied = true
            log(L("kulaklık değişikliği uygulamadı"))
        }
        // After a failed write the read still follows and refreshes the value; it must not clear this.
        checks.remove(at: i)
    }

    private func enqueue(_ frame: GaiaFrame) {
        guard channelOpen else { log(L("kanal hazır değil, komut gönderilmedi")); return }
        guard Self.isAllowed(frame, eqRange: eqRange) else {
            log(String(format: L("izin listesinde olmayan komut gönderilmedi: %@"), Self.hex(frame.bytes)))
            return
        }
        // A newer value for the same setting replaces the one still waiting.
        queue.removeAll { $0.command == frame.command && Self.sameBand($0, frame) }
        queue.append(frame)
        for bytes in expire() + nextAndRearm() where !link.write(bytes) { log(String(format: L("⚠︎ yazılamadı: %@"), Self.hex(bytes))) }
    }

    private static func sameBand(_ a: GaiaFrame, _ b: GaiaFrame) -> Bool {
        let perBand = [GaiaFrame.Command.setEQBand, GaiaFrame.Command.getEQBand]
        return !perBand.contains(a.command) || a.payload.first == b.payload.first
    }

    // MARK: Session

    private func next() -> [[UInt8]] {
        guard inFlight == nil else { return [] }
        while let frame = queue.first {
            // Last check before the wire: nothing outside the allowlist ever leaves.
            guard Self.isAllowed(frame, eqRange: eqRange) else {
                queue.removeFirst()
                log(String(format: L("izin listesinde olmayan komut gönderilmedi: %@"), Self.hex(frame.bytes)))
                continue
            }
            // A stale command waits at the head (a write still goes before its read-back) behind a barrier read.
            if staleCommands.contains(frame.command) {
                if let barrier = Self.barriers.first(where: { !staleCommands.contains($0) }) {
                    let read = GaiaFrame(command: barrier)
                    queue.removeAll { $0 == read }
                    queue.insert(read, at: 0)
                    continue
                }
                // Every barrier is stale: the device is not answering. The battery poll still goes (a late
                // reply to it is only a level); anything else would loop on a silent link, so it is dropped.
                if frame.command != GaiaFrame.Command.getBattery {
                    log(String(format: L("Sennheiser yanıt vermiyor, bekleyen %d komut bırakıldı"), queue.count))
                    queue.removeAll()
                    return []
                }
            }
            queue.removeFirst()
            inFlight = frame
            sentAt = now()
            return [frame.bytes]
        }
        return []
    }

    /// `next()`, then the timer for the reply in flight, if any.
    private func nextAndRearm() -> [[UInt8]] {
        let out = next()
        guard channelOpen else { return out }
        if let sentAt {
            armTimer(after: sentAt.addingTimeInterval(Self.timeout).timeIntervalSince(now()))
        } else {
            disarmTimer()
        }
        return out
    }

    private func expire() -> [[UInt8]] {
        guard let req = inFlight, let sentAt, now().timeIntervalSince(sentAt) >= Self.timeout else { return [] }
        inFlight = nil
        self.sentAt = nil
        buffer = []   // a half frame from the late reply would shift every later one
        staleCommands.insert(req.command)
        logFailure("TIMEOUT", String(format: L("%@ yanıtsız kaldı (zaman aşımı), atlandı"), String(format: "0x%04X", req.command)))
        check(req, failed: true)
        return next()
    }

    private func handle(_ f: GaiaFrame, request: GaiaFrame) {
        if f.isError {
            logFailure(f.payload.first.map { String(format: "PROTOCOL_ERROR(0x%02X)", $0) } ?? "PROTOCOL_ERROR",
                       String(format: L("komut 0x%04X hata döndü"), f.requestCommand)
                           + (f.payload.first.map { String(format: L(" (kod 0x%02X)"), $0) } ?? ""))
            return
        }
        let p = f.payload
        switch f.requestCommand {
        case GaiaFrame.Command.getBattery:
            guard p.count == 1, p[0] <= 100 else { return }
            battery = Int(p[0])
            log(String(format: L("pil %@"), percentText(Int(p[0]))))
            reportBattery(BatteryLevels(main: Int(p[0])))
        case GaiaFrame.Command.getModel:
            let text = p.prefix { $0 != 0 }
            guard !text.isEmpty else { return }
            model = String(decoding: text, as: UTF8.self)
            log("model \(model ?? "?")")
        case GaiaFrame.Command.getFirmware:
            guard p.count == 6 else { return }
            firmware = stride(from: 0, to: 6, by: 2).map { String(Int(p[$0]) << 8 | Int(p[$0 + 1])) }.joined(separator: ".")
            log(String(format: L("yazılım %@"), firmware ?? "?"))
        case GaiaFrame.Command.getANC:
            guard p.count == 1, p[0] <= 1 else { return }
            ancOn = p[0] == 1
            log(String(format: L("ANC %@"), Self.onOff(ancOn == true)))
        case GaiaFrame.Command.getNoiseModes:
            guard let modes = SennheiserNoiseModes(payload: p) else { return }
            noiseModes = modes
            log(String(format: L("rüzgâr %@, ortam sesi %@, uyarlanır %@"),
                       modes.antiWind.map { Self.antiWindTitle($0) } ?? "?",
                       Self.onOff(modes.transparency), Self.onOff(modes.adaptive)))
        case GaiaFrame.Command.getBassBoost:
            guard p.count == 1, p[0] <= 1 else { return }
            bassBoost = p[0] == 1
            log(String(format: L("bas güçlendirme %@"), Self.onOff(bassBoost)))
        case GaiaFrame.Command.getEQRange:
            guard let range = SennheiserEQRange(payload: p) else { return }
            eqRange = range
            eq = Array(repeating: nil, count: range.bands)
            log(String(format: L("EQ %d bant, %@…%@ dB"), range.bands, Self.dbText(range.min), Self.dbText(range.max)))
            queue += (0..<range.bands).map { Self.getEQBand(UInt8($0)) }
        case GaiaFrame.Command.getEQBand:
            // The reply has no band number: it belongs to the band that was asked.
            guard p.count == 1, let band = request.payload.first.map(Int.init), eq.indices.contains(band) else { return }
            let gain = Int(Int8(bitPattern: p[0]))
            let range = eqRange ?? .fallback
            guard (range.min...range.max).contains(gain) else { return }
            eq[band] = gain
            log(String(format: L("EQ bant %d: %@ dB"), band + 1, Self.dbText(gain)))
        default:
            break   // write acknowledgements carry nothing; the read that follows does
        }
    }

    private static func onOff(_ v: Bool?) -> String { v.map { $0 ? L("açık") : L("kapalı") } ?? "?" }

    static func antiWindTitle(_ w: SennheiserNoiseModes.AntiWind) -> String {
        switch w {
        case .off: return L("Kapalı")
        case .max: return L("En yüksek")
        case .auto: return L("Otomatik")
        }
    }

    /// dB x 10 as dB with one decimal and a sign, e.g. -30 → "-3.0".
    static func dbText(_ tenths: Int) -> String { String(format: "%+.1f", Double(tenths) / 10) }

    /// The same for the screen, written as in the user's language ("-3,0 dB").
    static func dbLabel(_ tenths: Int, locale: Locale = .current) -> String {
        (Double(tenths) / 10).formatted(.number.precision(.fractionLength(1)).sign(strategy: .always()).locale(locale)) + " dB"
    }
}

extension SennheiserAdapter: SelfTestReporting {
    var selfTestFields: [(String, String?)] {
        [("Sennheiser channel", channelOpen ? "open" : nil),
         ("Sennheiser model", model),
         ("Sennheiser firmware", firmware),
         ("Sennheiser battery", battery.map { "\($0)%" }),
         ("Sennheiser ANC", ancOn.map { $0 ? "on" : "off" }),
         ("Sennheiser bass boost", bassBoost.map { $0 ? "on" : "off" }),
         ("Sennheiser EQ", eq.isEmpty ? nil : eq.map { $0.map(String.init) ?? "?" }.joined(separator: " "))]
    }
}

// MARK: Headphones tab > Sennheiser data (experimental)

struct SennheiserAdapterSection: View {
    @ObservedObject var adapter: SennheiserAdapter

    var body: some View {
        Section {
            if let m = adapter.model { LabeledContent("Model") { Text(verbatim: m).foregroundStyle(.secondary).textSelection(.enabled) } }
            if let f = adapter.firmware { LabeledContent("Kulaklık yazılımı") { Text(verbatim: f).foregroundStyle(.secondary).textSelection(.enabled) } }
            if let b = adapter.battery { LabeledContent("Pil") { Text(verbatim: percentText(b)).foregroundStyle(.secondary) } }
            if let on = adapter.ancOn {
                Toggle("Gürültü engelleme", isOn: Binding(get: { on }, set: { adapter.setANC($0) }))
            }
            if let n = adapter.noiseModes {
                let writable = n.payload != nil
                if let a = n.adaptive {
                    Toggle("Uyarlanabilir gürültü engelleme", isOn: Binding(get: { a }, set: { adapter.setAdaptive($0) }))
                        .disabled(!writable)
                }
                if let t = n.transparency {
                    Toggle("Şeffaf mod", isOn: Binding(get: { t }, set: { adapter.setTransparency($0) }))
                        .disabled(!writable)
                }
                if let w = n.antiWind {
                    Picker("Rüzgâr azaltma", selection: Binding(get: { w }, set: { adapter.setAntiWind($0) })) {
                        ForEach([SennheiserNoiseModes.AntiWind.off, .max, .auto], id: \.self) { v in
                            Text(verbatim: SennheiserAdapter.antiWindTitle(v)).tag(v)
                        }
                    }
                    .disabled(!writable)
                }
            }
            if let bb = adapter.bassBoost {
                Toggle("Bas güçlendirme", isOn: Binding(get: { bb }, set: { adapter.setBassBoost($0) }))
            }
            if let range = adapter.eqRange {
                // One step = 1 dB; the headphones count in tenths.
                ForEach(Array(adapter.eq.enumerated()), id: \.offset) { band, gain in
                    if let gain {
                        Stepper(value: Binding(get: { adapter.eqTarget(band) ?? gain }, set: { adapter.setEQ(band: band, gain: $0) }),
                                in: range.min...range.max, step: 10) {
                            LabeledContent(String(format: L("EQ bandı %d"), band + 1)) {
                                Text(verbatim: SennheiserAdapter.dbLabel(gain)).monospacedDigit().foregroundStyle(.secondary)
                            }
                        }
                        .accessibilityValue(Text(verbatim: SennheiserAdapter.dbLabel(gain)))   // not the raw tenths ("-30")
                    }
                }
            }
            if adapter.changeNotApplied {
                Label("Kulaklık son değişikliği uygulamadı. Gösterilen değerler kulaklıktan okundu.", systemImage: "exclamationmark.triangle")
                    .font(.caption).foregroundStyle(.orange)
            }
            if adapter.model == nil && adapter.battery == nil && adapter.ancOn == nil {
                Text("Henüz veri gelmedi. Kulaklık Sennheiser kontrol kanalını açarsa burada görünür.").font(.caption).foregroundStyle(.secondary)
            }
        } header: {
            HStack { Text("Sennheiser verisi (deneysel)"); ExperimentalBadge() }
        } footer: {
            Text("Donanımda test edilmedi. Yalnız kaynaklarda cihazda gözlenmiş komutlar gönderilir; her değişiklikten sonra değer yeniden okunur.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .disabled(!adapter.channelOpen)
    }
}
