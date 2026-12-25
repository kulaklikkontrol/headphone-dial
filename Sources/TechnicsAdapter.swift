// Source:  [TAZ] technics-az100-windows-app, rev fe4ce85, docs/PROTOCOL.md, MIT licence, read 25.11.2026.
//          Summarised in docs/protocols/technics.md (rows quoted as [TAZ] <row> below). Only protocol
//          facts were taken (transport, frame layout, ids, payload meaning); no code was copied.
// Status:  EXPERIMENTAL - not tested on real Technics earbuds. Read-only in the app: model gate, ANC /
//          ambient, multipoint, earbud and case batteries. Nothing is written before the model gate passes.
//          A request that is not answered in time is dropped; three in a row close the channel and the
//          battery falls back to macOS's (VendorSessionAdapter).
// SAFETY:  id 65 (factory reset) and id 90 (LE Audio switch, wipes every pairing) are NEVER sent
//          ([TAZ] "Yasak id'ler"). The frame encoder refuses them and the adapter drops any outgoing
//          frame that carries them; TechnicsAdapterTests locks both layers.
import Foundation

/// One Airoha RACE frame ([TAZ] "Çerçeve"): 05, type, length (u16 LE), id (u16 LE), data.
/// Assumption (not stated in the note, unverified): the length counts the id and the data.
struct TechnicsRaceFrame: Equatable {
    var type: UInt8
    var id: UInt16
    var data: [UInt8] = []

    static let start: UInt8 = 0x05                 // [TAZ] Çerçeve
    static let request: UInt8 = 0x5A               // [TAZ] Çerçeve: istek
    static let response: UInt8 = 0x5B              // [TAZ] Çerçeve: yanıt
    static let notification: UInt8 = 0x5D         // [TAZ] Çerçeve: bildirim
    static let headerLength = 4                    // 05, type, length (2)

    enum ID {
        static let getModelID: UInt16 = 0           // [TAZ] Model kapısı: GetModelId
        static let getANC: UInt16 = 10              // [TAZ] ANC / ambient: GET
        static let setANC: UInt16 = 11              // [TAZ] ANC / ambient: SET
        static let getMultipoint: UInt16 = 50       // [TAZ] Multipoint: get
        static let setMultipoint: UInt16 = 51       // [TAZ] Multipoint: set
        static let caseBattery: UInt16 = 64         // [TAZ] Pil: kutu
        static let earbudBattery: UInt16 = 3286     // [TAZ] Pil: kulaklık [rol]
    }

    /// [TAZ] Yasak id'ler: 65 = factory reset, 90 = LE Audio (deletes all pairings). Never sent.
    static let forbiddenIDs: Set<UInt16> = [65, 90]

    /// The only way to build a request. Nil for a forbidden id.
    static func makeRequest(id: UInt16, data: [UInt8] = []) -> TechnicsRaceFrame? {
        guard !forbiddenIDs.contains(id), data.count <= Int(UInt16.max) - 2 else { return nil }
        return TechnicsRaceFrame(type: request, id: id, data: data)
    }

    /// Nil when the frame carries a forbidden id (a request built any other way still cannot go out).
    var bytes: [UInt8]? {
        guard !Self.forbiddenIDs.contains(id) else { return nil }
        return [Self.start, type] + Self.le(UInt16(data.count + 2)) + Self.le(id) + data
    }

    /// The id field of an encoded frame, for the outgoing guard.
    static func id(of bytes: [UInt8]) -> UInt16? {
        guard bytes.count >= headerLength + 2, bytes[0] == start else { return nil }
        return UInt16(bytes[4]) | UInt16(bytes[5]) << 8
    }

    /// Takes every complete frame off the front of `buffer`. Bytes that cannot start a frame
    /// (wrong start byte, unknown type, length below 2) are skipped one at a time.
    static func parseMany(_ buffer: inout [UInt8]) -> [TechnicsRaceFrame] {
        var out: [TechnicsRaceFrame] = []
        var i = 0
        while buffer.count - i >= headerLength {
            let type = buffer[i + 1]
            let length = Int(buffer[i + 2]) | Int(buffer[i + 3]) << 8
            guard buffer[i] == start, [request, response, notification].contains(type), length >= 2 else { i += 1; continue }
            guard buffer.count - i >= headerLength + length else { break }
            let body = Array(buffer[(i + headerLength)..<(i + headerLength + length)])
            out.append(TechnicsRaceFrame(type: type, id: UInt16(body[0]) | UInt16(body[1]) << 8, data: Array(body.dropFirst(2))))
            i += headerLength + length
        }
        while i < buffer.count, buffer[i] != start { i += 1 }
        buffer.removeFirst(i)
        return out
    }

    private static func le(_ v: UInt16) -> [UInt8] { [UInt8(v & 0xFF), UInt8(v >> 8)] }
}

/// [TAZ] ANC / ambient payload: [mode (1 ANC, 2 ambient), ncLevel, ambLevel], levels 1..100.
struct TechnicsNoiseControl: Equatable {
    enum Mode: UInt8 { case anc = 1, ambient = 2 }
    var mode: Mode
    var ncLevel: UInt8
    var ambientLevel: UInt8

    init?(mode: Mode, ncLevel: UInt8, ambientLevel: UInt8) {
        guard (1...100).contains(ncLevel), (1...100).contains(ambientLevel) else { return nil }
        self.mode = mode
        self.ncLevel = ncLevel
        self.ambientLevel = ambientLevel
    }

    init?(data: [UInt8]) {
        guard data.count >= 3, let mode = Mode(rawValue: data[0]) else { return nil }
        self.init(mode: mode, ncLevel: data[1], ambientLevel: data[2])
    }

    var data: [UInt8] { [mode.rawValue, ncLevel, ambientLevel] }
}

/// Technics EAH-AZ100 (Airoha RACE over RFCOMM).
@MainActor
final class TechnicsAdapter: VendorSessionAdapter {
    override class var kind: AdapterKind { .technics }
    override class var serviceUUID: String { "00000000-0000-0000-0099-AABBCCDDEEFF" }   // [TAZ] Taşıma
    override class var label: String { "Technics" }

    /// [TAZ] Model kapsamı: only the AZ100 is described. The RACE UUID alone is shared by other
    /// Airoha products, so it needs the name too.
    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard ExperimentalAdapters.ownSwitchAllows(kind), id.isAudio else { return 0 }   // own switch: HuaweiAdapter.swift
        let name = id.name.uppercased()
        guard name.contains("AZ100") else { return 0 }
        return id.serviceUUIDs.contains(serviceUUID) ? 60 : 55
    }

    /// [TAZ] Model kapısı: GetModelId bytes 0..1 (LE) must be 0xA0...0xA3.
    static let modelIDs: ClosedRange<UInt16> = 0xA0...0xA3
    /// Earbud roles for id 3286. Assumption (unverified): 0 = left, 1 = right.
    static let roles: [UInt8] = [0, 1]

    private var buffer: [UInt8] = []
    private var queue: [TechnicsRaceFrame] = []
    private(set) var inFlight: TechnicsRaceFrame?
    private(set) var modelID: UInt16?
    /// True once GetModelId answered with a known AZ100 id: only then is anything else asked.
    private(set) var modelGatePassed = false
    private(set) var noiseControl: TechnicsNoiseControl?
    private(set) var multipoint: Bool?
    private(set) var left: Int?
    private(set) var right: Int?
    private(set) var caseLevel: Int?

    override func channelDidOpen() -> [[UInt8]] {
        buffer = []
        inFlight = nil
        modelGatePassed = false
        modelID = nil
        queue = [TechnicsRaceFrame.makeRequest(id: TechnicsRaceFrame.ID.getModelID)].compactMap { $0 }
        return next()
    }

    override func vendorRefresh() -> [[UInt8]] {
        guard modelGatePassed else { return [] }
        for frame in Self.batteryRequests where inFlight != frame && !queue.contains(frame) { queue.append(frame) }
        return next()
    }

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        buffer += bytes
        let pending = buffer.count
        let frames = noted(TechnicsRaceFrame.parseMany(&buffer), { $0.bytes })
        let skipped = pending - buffer.count - frames.reduce(0) { $0 + TechnicsRaceFrame.headerLength + 2 + $1.data.count }
        if skipped > 0 { logFailure("PARSE", String(format: L("%d bayt çerçeve dışı atlandı"), skipped)) }
        var out: [[UInt8]] = []
        for frame in frames {
            if frame.type == TechnicsRaceFrame.notification {
                handleValue(id: frame.id, data: frame.data, request: nil)
                continue
            }
            guard frame.type == TechnicsRaceFrame.response, let req = inFlight, frame.id == req.id else { continue }
            inFlight = nil
            replyReceived()
            handleValue(id: frame.id, data: frame.data, request: req)
            out += next()
        }
        return out
    }

    // Not wired to the UI (untested on hardware). Writes are refused until the model gate passed.
    // Each returns the bytes it put on the channel (empty when refused or queued behind a request).
    @discardableResult
    func setNoiseControl(_ value: TechnicsNoiseControl) -> [[UInt8]] {
        enqueueWrite(TechnicsRaceFrame.makeRequest(id: TechnicsRaceFrame.ID.setANC, data: value.data))   // [TAZ] ANC SET id 11
    }

    /// Assumption (unverified): one byte, 1 = on.
    @discardableResult
    func setMultipoint(_ on: Bool) -> [[UInt8]] {
        enqueueWrite(TechnicsRaceFrame.makeRequest(id: TechnicsRaceFrame.ID.setMultipoint, data: [on ? 1 : 0]))   // [TAZ] Multipoint set id 51
    }

    static let readRequests: [TechnicsRaceFrame] = [
        TechnicsRaceFrame.makeRequest(id: TechnicsRaceFrame.ID.getANC),          // [TAZ] ANC GET id 10
        TechnicsRaceFrame.makeRequest(id: TechnicsRaceFrame.ID.getMultipoint),   // [TAZ] Multipoint get id 50
    ].compactMap { $0 } + batteryRequests

    static let batteryRequests: [TechnicsRaceFrame] = (roles.map {
        TechnicsRaceFrame.makeRequest(id: TechnicsRaceFrame.ID.earbudBattery, data: [$0])   // [TAZ] Pil: id 3286 [rol]
    } + [TechnicsRaceFrame.makeRequest(id: TechnicsRaceFrame.ID.caseBattery)]).compactMap { $0 }   // [TAZ] Pil: kutu id 64

    /// Every id this adapter can ever put on the wire.
    static let sendableIDs: Set<UInt16> = Set((readRequests + [TechnicsRaceFrame.makeRequest(id: TechnicsRaceFrame.ID.getModelID)!]).map(\.id))
        .union([TechnicsRaceFrame.ID.setANC, TechnicsRaceFrame.ID.setMultipoint])

    private func enqueueWrite(_ frame: TechnicsRaceFrame?) -> [[UInt8]] {
        guard modelGatePassed, channelOpen, let frame else { return [] }
        queue.append(frame)
        let out = next()
        for bytes in out where !link.write(bytes) { log(String(format: L("⚠︎ yazılamadı: %@"), Self.hex(bytes))) }
        return out
    }

    private func next() -> [[UInt8]] {
        guard inFlight == nil, !queue.isEmpty else { return [] }
        let frame = queue.removeFirst()
        // Second guard: whatever built the frame, a forbidden id never leaves this adapter.
        guard let bytes = Self.outgoing(frame) else { return next() }
        inFlight = frame
        awaitReply()
        return [bytes]
    }

    override func requestTimedOut() -> [[UInt8]] {
        inFlight = nil
        return next()
    }

    override func sessionEnded() {
        buffer = []
        queue = []
        inFlight = nil
        left = nil
        right = nil
        caseLevel = nil
    }

    /// Encodes a frame for the wire; nil (dropped) for a forbidden id or an id outside `sendableIDs`.
    static func outgoing(_ frame: TechnicsRaceFrame) -> [UInt8]? {
        guard frame.type == TechnicsRaceFrame.request, sendableIDs.contains(frame.id),
              let bytes = frame.bytes, let id = TechnicsRaceFrame.id(of: bytes),
              !TechnicsRaceFrame.forbiddenIDs.contains(id) else { return nil }
        return bytes
    }

    private func handleValue(id: UInt16, data d: [UInt8], request: TechnicsRaceFrame?) {
        switch id {
        case TechnicsRaceFrame.ID.getModelID:
            guard request != nil else { return }
            guard d.count >= 2 else { logFailure("PARSE", L("model kimliği okunamadı; yalnız temel kontroller")); return }
            let value = UInt16(d[0]) | UInt16(d[1]) << 8
            modelID = value
            guard Self.modelIDs.contains(value) else {
                log(String(format: L("tanınmayan model 0x%04X; kanala bir şey yazılmıyor, temel kontroller sürüyor"), value))
                queue = []
                return
            }
            modelGatePassed = true
            log(String(format: L("model 0x%04X (AZ100)"), value))
            queue = Self.readRequests
        case TechnicsRaceFrame.ID.getANC, TechnicsRaceFrame.ID.setANC:
            guard modelGatePassed, let nc = TechnicsNoiseControl(data: d) else { return }
            noiseControl = nc
            log(String(format: L("%@, gürültü engelleme %d, ortam sesi %d"),
                       nc.mode == .anc ? L("ANC") : L("ortam sesi"), Int(nc.ncLevel), Int(nc.ambientLevel)))
        case TechnicsRaceFrame.ID.getMultipoint:
            guard modelGatePassed, let v = d.first, v <= 1 else { return }
            multipoint = v == 1
            log(String(format: L("çoklu bağlantı %@"), v == 1 ? L("açık") : L("kapalı")))
        case TechnicsRaceFrame.ID.earbudBattery:
            // Assumption (unverified): reply data = [role, level].
            guard modelGatePassed, d.count >= 2, d[1] <= 100 else { return }
            if request.map({ $0.data.first == d[0] }) == false { return }
            switch d[0] {
            case 0: left = Int(d[1])
            case 1: right = Int(d[1])
            default: return
            }
            publishBattery()
        case TechnicsRaceFrame.ID.caseBattery:
            // Assumption (unverified): the first data byte is the level.
            guard modelGatePassed, let v = d.first, v <= 100 else { return }
            caseLevel = Int(v)
            publishBattery()
        default:
            break   // unknown reply: the generic layer keeps working
        }
    }

    private func publishBattery() {
        var b = BatteryLevels()
        b.left = left
        b.right = right
        b.caseLevel = caseLevel
        log(String(format: L("pil sol %@, sağ %@, kutu %@"),
                   left.map(percentText) ?? "?", right.map(percentText) ?? "?", caseLevel.map(percentText) ?? "?"))
        reportBattery(b)
    }
}
