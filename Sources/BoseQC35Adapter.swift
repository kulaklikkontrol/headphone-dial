// Sources: [Z] lukasz-zet/bose-macos-utility, rev a4c919f, MIT: packets sniffed while its author used the
//              official app with a QC35.
//          [A] AlxLifanov/bose-utility-python, rev 6260fbc, MIT: PROTOCOL.md, observed on one QC35 (I),
//              product 400C, firmware 1.0.6 and 3.0.3.
//          Read 2026-12-23, summarised in docs/protocols/bose-qc35.md. Independent of the source of
//          BoseAdapter.swift; only its packet layout type is shared. No code was copied.
// Scope:   QuietComfort 35 of the first generation. Its noise cancelling is another function (1.6)
//          than the newer models' modes (31.3). The QC35 II is not covered by these sources.
// Status:  EXPERIMENTAL - not tested on our own hardware. Off by default (Bose switch). Address and
//          serial number (0.6, 0.7, 4.9) are never asked for.
import Foundation

@MainActor
final class BoseQC35Adapter: QueuedBrandAdapter, BrandControls {
    override class var kind: AdapterKind { .bose }
    /// [Z] looks for "SPP Dev"; on [A]'s unit the record had no name. The channel number varies.
    override class var recordNames: [String?] { ["SPP Dev", nil] }
    override class var label: String { "Bose QC35" }

    static let productID: UInt16 = 0x400C

    /// The product ID decides when macOS knows it; otherwise the name, which must not say "II".
    override class func matchScore(_ id: DeviceIdentity) -> Int {
        guard id.isAudio else { return 0 }
        if id.vendorID == BoseAdapter.companyID, let product = id.productID { return product == productID ? 62 : 0 }
        let n = id.squashedName
        guard n.contains("QC35") || n.contains("QUIETCOMFORT35"), !n.contains("35II"), !n.contains("352") else { return 0 }
        return 62
    }

    static let version = BMAPKey(block: 0, function: 1)
    static let product = BMAPKey(block: 0, function: 3)
    static let firmware = BMAPKey(block: 0, function: 5)
    static let noise = BMAPKey(block: 1, function: 6)

    private static let levels = [BrandChoice(id: 1, title: L("Gürültü engelleme: yüksek")), BrandChoice(id: 3, title: L("Gürültü engelleme: düşük")),
                                 BrandChoice(id: 0, title: L("Kapalı"))]
    private(set) var noiseSelection: Int?
    private var buffer: [UInt8] = []

    /// Offered only after the headphones reported a level: firmware 1.0.6 has no such function.
    var noiseChoices: [BrandChoice] { noiseSelection == nil ? [] : Self.levels }

    /// Blocks 0 to 5 and functions 0 to 15 only, so both fit one byte.
    private static func id(_ key: BMAPKey) -> UInt8 { key.block << 4 | key.function & 0x0F }

    private func get(_ key: BMAPKey) -> Request {
        Request(id: Self.id(key), bytes: BMAPFrame(block: key.block, function: key.function, op: .get).bytes)
    }

    func selectNoise(_ id: Int) {
        guard noiseSelection != nil, Self.levels.contains(where: { $0.id == id }) else { return }
        submit([Request(id: Self.id(Self.noise), bytes: BMAPFrame(block: 1, function: 6, op: .setGet, payload: [UInt8(id)]).bytes)])
    }

    override func channelDidOpen() -> [[UInt8]] {
        buffer = []
        return enqueue([get(Self.version), get(Self.product)])   // the rest only after the product ID was checked
    }

    override func vendorRefresh() -> [[UInt8]] { inFlight == nil && productConfirmed ? enqueue([get(.battery)]) : [] }

    private var productConfirmed = false

    override func receive(_ bytes: [UInt8]) -> [[UInt8]] {
        buffer += bytes
        let frames: [BMAPFrame]
        do { frames = try BMAPFrame.parseMany(&buffer) } catch {
            logFailure("PARSE", String(format: L("bozuk paket (operatör geçersiz), tampon temizlendi: %@"), Self.hex(bytes)))
            return []
        }
        var out: [[UInt8]] = []
        for frame in noted(frames, { $0.bytes }) where frame.op == .status || frame.op == .error {
            let isReply = frame.block <= 5 && frame.function <= 15 && answered(Self.id(frame.key))
            if frame.op == .status { out += status(frame) } else if isReply {
                logFailure("PROTOCOL_ERROR(\(frame.payload.first.map(String.init) ?? "-"))",
                           String(format: L("%@ hata %d döndü"), frame.key.description, Int(frame.payload.first ?? 0)))
            }
            if isReply { out += next() }
        }
        return out
    }

    private func status(_ frame: BMAPFrame) -> [[UInt8]] {
        let p = frame.payload
        switch frame.key {
        case Self.product where p.count >= 2:
            let product = UInt16(p[0]) << 8 | UInt16(p[1])
            guard product == Self.productID else {
                log(String(format: L("ürün kimliği %04X, QC35 değil; ayar gönderilmeyecek"), Int(product)))
                return []
            }
            guard !productConfirmed else { return [] }
            productConfirmed = true
            return enqueue([get(.battery), get(Self.firmware), get(Self.noise)])
        case .battery:
            if let level = p.first, level <= 100 { reportBattery(BatteryLevels(main: Int(level))) }
        case Self.firmware:
            log("firmware " + (String(bytes: p.filter { (0x20..<0x7F).contains($0) }, encoding: .ascii) ?? "?"))
        case Self.noise where productConfirmed:
            guard let level = p.first else { break }
            noiseSelection = Int(level)
            log(String(format: L("gürültü modu %@"), Self.levels.first { $0.id == Int(level) }?.title ?? "\(level)"))
        default: break
        }
        return []
    }

    override func sessionEnded() {
        super.sessionEnded()
        buffer = []
        noiseSelection = nil
        productConfirmed = false
    }
}
