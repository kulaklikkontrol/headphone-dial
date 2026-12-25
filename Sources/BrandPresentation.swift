// What the brand screens show, kept free of SwiftUI state so it can be unit tested: the brand's
// accent colour (made readable in light and dark mode), the honest support badge, and the
// per-model "what it has / what the Mac manages" matrix.
import SwiftUI

// MARK: - Accent colour

enum BrandAccent {
    struct RGB: Equatable {
        var r: Double, g: Double, b: Double
    }

    /// Selected tabs put white text on the accent: no brighter than this (≥ 3.5:1 against white).
    static let maxLuminance = 0.25
    /// In dark mode a near-black accent would vanish: lifted until it reads on the dark window.
    static let minDarkLuminance = 0.06
    static let liftedDarkLuminance = 0.14

    static func parse(_ hex: String?) -> RGB? {
        guard var s = hex?.trimmingCharacters(in: .whitespaces), !s.isEmpty else { return nil }
        if s.hasPrefix("#") { s.removeFirst() }
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return nil }
        return RGB(r: Double((v >> 16) & 0xFF) / 255, g: Double((v >> 8) & 0xFF) / 255, b: Double(v & 0xFF) / 255)
    }

    /// WCAG relative luminance.
    static func luminance(_ c: RGB) -> Double {
        func lin(_ v: Double) -> Double { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
        return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b)
    }

    static func mix(_ c: RGB, with t: RGB, _ f: Double) -> RGB {
        RGB(r: c.r + (t.r - c.r) * f, g: c.g + (t.g - c.g) * f, b: c.b + (t.b - c.b) * f)
    }

    /// Too bright (Jabra yellow): darkened. Dark mode and near black (Sony, Bose): lifted to a grey.
    static func adjusted(_ c: RGB, dark: Bool) -> RGB {
        var out = c
        var f = 0.0
        while luminance(out) > maxLuminance, f < 1 {
            f += 0.05
            out = mix(c, with: RGB(r: 0, g: 0, b: 0), f)
        }
        if dark, luminance(out) < minDarkLuminance {
            f = 0
            let base = out
            while luminance(out) < liftedDarkLuminance, f < 1 {
                f += 0.05
                out = mix(base, with: RGB(r: 1, g: 1, b: 1), f)
            }
        }
        return out
    }

    static func color(hex: String?, dark: Bool) -> Color? {
        guard let c = parse(hex) else { return nil }
        let a = adjusted(c, dark: dark)
        return Color(.sRGB, red: a.r, green: a.g, blue: a.b, opacity: 1)
    }
}

// MARK: - Support badge

/// How much the app does for these headphones, said plainly.
enum SupportBadge: Equatable {
    /// Our own adapter, checked on real hardware (WH-1000XM5 only).
    case tested
    /// Vendor protocol from open sources or an untested Sony model: may show more, may be wrong.
    case experimental
    /// A brand in the catalog with our own control adapter (Sony): only one model is tested.
    case adapter
    /// The Bluetooth layer only: macOS connects, plays and reports the battery.
    case macOS
    /// The brand's control protocol is closed: Mac control is planned, the headphones' buttons do it.
    case planned

    /// The connected device.
    /// `behavior`: a brand whose controls are planned shows that here too, as in Settings > Brands.
    static func current(adapterKind: AdapterKind, isHardwareTested: Bool, behavior: BrandBehavior? = nil) -> SupportBadge {
        if isHardwareTested { return .tested }
        switch adapterKind {
        case .sony, .fastPair, .sennheiser, .bose, .huawei, .technics, .jbl, .samsung, .cmf, .redmi, .qcy, .realme: return .experimental
        case .generic: return behavior?.support == .planned ? .planned : .macOS
        }
    }

    /// A brand in the catalog (Settings > Brands).
    static func of(_ behavior: BrandBehavior) -> SupportBadge {
        switch behavior.support {
        case .full: return .adapter
        case .experimental: return .experimental
        case .planned: return .planned
        case .standard: return .macOS
        }
    }

    /// One model in the catalog: only a model checked on real hardware is "tested"; the other models
    /// of a brand with a Mac control adapter are experimental.
    static func of(brand: BrandProfile, model: ModelProfile) -> SupportBadge {
        if brand.id == "sony", model.verifiedOnHardware == true { return .tested }
        let badge = of(BrandBehavior.of(brand.id, modelID: model.id))
        return badge == .adapter ? .experimental : badge
    }

    var title: String {
        switch self {
        case .tested: return L("XM5'te test edildi")
        case .adapter: return L("Mac kontrolü · yalnız XM5 test edildi")
        case .experimental: return L("Deneysel")
        case .macOS: return L("macOS yönetiyor")
        case .planned: return L("macOS yönetiyor · Mac kontrolü planlı")
        }
    }

    var symbol: String {
        switch self {
        case .tested: return "checkmark.seal.fill"
        case .adapter: return "slider.horizontal.3"
        case .experimental: return "flask"
        case .macOS: return "laptopcomputer"
        case .planned: return "calendar.badge.clock"
        }
    }

    var help: String {
        switch self {
        case .tested:
            return L("Sony WH-1000XM5 gerçek cihazda test edildi. Son deneme 24 Aralık 2026'da 1.8 (25) sürümüyle yapıldı: bağlantı ve pil. Gürültü modları ve ekolayzer ön ayarları 23 Aralık 2026'da 1.7 sürümüyle denendi.")
        case .adapter:
            return L("Bu markanın kontrol adaptörü var. Yalnız Sony WH-1000XM5 gerçek cihazda test edildi; diğer modeller deneysel.")
        case .experimental:
            return L("Deneysel: bu kulaklık gerçek cihazda test edilmedi. Kulaklık yanıt verirse ek bilgiler gösterilir; doğru oldukları doğrulanmadı.")
        case .macOS:
            return L("Bağlantı, sesi Mac'e alma ve (macOS bildiriyorsa) pil macOS üzerinden yönetilir. Kulaklığa özel ayarlar kulaklığın tuşlarından yapılır.")
        case .planned:
            return L("Bu markanın kontrol protokolü kapalı ve resmi açık bir dokümanı yok. Mac'ten kontrol planlı; şimdilik ayarlar kulaklığın tuşlarından yapılır.")
        }
    }
}

extension BrandBehavior {
    /// Why the Mac cannot control a brand yet, in the app's language. The catalog's own notes are our
    /// research, in English. Nothing / CMF has a note of its own (one model has an adapter).
    static func closedProtocolNote(brandID: String) -> String? {
        guard brandID != "nothing", SupportBadge.of(of(brandID)) == .planned else { return nil }
        return SupportBadge.planned.help
    }
}

// MARK: - Model matrix

/// One line of "what this model has and who manages it".
struct FeatureRow: Identifiable, Equatable {
    enum Badge: Equatable {
        /// The app changes it from the Mac.
        case fromMac
        /// The app shows it (read from macOS).
        case shown
        /// Read by an experimental brand adapter.
        case experimental
        /// macOS does it on its own.
        case macOS
        /// Done on the headphones (with the button steps, if known).
        case onDevice
        /// Done on the headphones; Mac control is planned (closed protocol).
        case planned
        /// Plain information.
        case info

        var title: String? {
            switch self {
            case .fromMac: return L("Mac'ten")
            case .shown: return L("Mac'te görünür")
            case .experimental: return L("Deneysel")
            case .macOS: return L("macOS yönetiyor")
            case .onDevice: return L("Kulaklıktan yapılır")
            case .planned: return L("Kulaklıktan yapılır · Mac'ten kontrol planlı")
            case .info: return nil
            }
        }
    }

    var id: String
    var symbol: String
    var title: String
    var value: String
    var badge: Badge
    /// The brand's own button steps ("Press and hold the Power button for 5 seconds").
    var steps: String?
    /// Shown under the value, not behind "How to".
    var note: String?
}

enum BrandFeatureMatrix {
    /// Rows for the matched model (or, with only the brand known, the brand's common facts).
    /// For the welcome: most models have no steps for this on the Headphones tab.
    static func modesHint(names: String, hasSteps: Bool) -> String {
        hasSteps ? String(format: L("%@: kulaklığın tuşundan değiştirilir; Kulaklık sekmesinde adımlar var."), names)
                 : names + "\n" + L("Modu kulaklığın tuşundan ya da markanın telefon uygulamasından değiştir.")
    }

    static func rows(match: BrandMatch, adapterKind: AdapterKind, batteryKnown: Bool) -> [FeatureRow] {
        let brand = match.brand
        let planned = match.behavior.support == .planned
        let manual: FeatureRow.Badge = planned ? .planned : .onDevice
        var rows: [FeatureRow] = []
        guard let model = match.model else {
            rows.append(FeatureRow(id: "model", symbol: "questionmark.circle", title: L("Model"),
                                   value: L("Tanınmadı — marka adından eşleşti. Modeli yukarıdan seçebilirsin."), badge: .info))
            if let how = brand.multipointHowTo?.steps {
                rows.append(FeatureRow(id: "multipoint", symbol: "point.3.connected.trianglepath.dotted", title: L("Çoklu bağlantı"),
                                       value: L("Modele göre değişir"), badge: .onDevice, steps: how))
            }
            if let pairing = brand.pairingMode?.steps {
                rows.append(FeatureRow(id: "pairing", symbol: "dot.radiowaves.left.and.right", title: L("Eşleştirme modu"),
                                       value: L("Yeni cihaz eklemek için"), badge: .onDevice, steps: pairing))
            }
            return rows
        }

        var form = model.form.label
        if let year = model.year { form += " · \(year)" }
        rows.append(FeatureRow(id: "form", symbol: model.form.symbol, title: L("Tasarım"), value: form, badge: .info))

        let modes = model.listeningModes
        if model.hasNoiseControl {
            let names = modes.map(brand.term(for:)).joined(separator: " · ")
            let badge: FeatureRow.Badge
            switch adapterKind {
            case .sony: badge = .fromMac
            case .fastPair, .sennheiser, .bose, .huawei, .technics, .jbl, .samsung, .cmf, .redmi, .qcy, .realme: badge = .experimental
            case .generic: badge = manual
            }
            rows.append(FeatureRow(id: "modes", symbol: "ear.and.waveform", title: L("Dinleme modları"), value: names,
                                   badge: badge, steps: badge == .fromMac ? nil : model.buttonSteps?.switchMode?.steps))
        } else if model.modesUnknown != true {
            rows.append(FeatureRow(id: "modes", symbol: "ear", title: L("Dinleme modları"),
                                   value: L("Gürültü engelleme yok"), badge: .info))
        }

        switch model.multipoint {
        case true?:
            rows.append(FeatureRow(id: "multipoint", symbol: "point.3.connected.trianglepath.dotted", title: L("Çoklu bağlantı"),
                                   value: L("Var — telefon bağlı kalırken ses Mac'e gelir"),
                                   badge: adapterKind == .sony ? .fromMac : .macOS,
                                   steps: model.buttonSteps?.multipoint?.steps ?? brand.multipointHowTo?.steps))
        case false?:
            let value = match.behavior.macOSManagesSwitching
                ? L("Yok — Apple cihazları arasında otomatik geçiş yapar")
                : L("Yok — aynı anda tek cihaz; geçerken Mac'e çek")
            rows.append(FeatureRow(id: "multipoint", symbol: "point.3.connected.trianglepath.dotted", title: L("Çoklu bağlantı"),
                                   value: value, badge: match.behavior.macOSManagesSwitching ? .macOS : .info))
        case nil:
            break
        }

        if let codecs = model.codecs, !codecs.isEmpty {
            rows.append(FeatureRow(id: "codecs", symbol: "waveform", title: L("Kodekler"),
                                   value: codecs.joined(separator: ", "), badge: .macOS))
        }

        if model.wearDetection == true {
            rows.append(FeatureRow(id: "wear", symbol: "hand.raised", title: L("Çıkarınca durdurma, takınca sürdürme"),
                                   value: L("Var — kulaklık kendisi yapar"), badge: .info))
        }

        if let hours = model.batteryHours {
            var value = String(format: L("%@ dinleme"), durationText(hours: hours))
            if let c = model.caseHours { value += " · " + String(format: L("kutuyla %@"), durationText(hours: c)) }
            rows.append(FeatureRow(id: "battery", symbol: model.isTrueWireless ? "battery.75percent" : "battery.100percent",
                                   title: L("Pil"), value: value,
                                   badge: batteryKnown ? .shown : .info,
                                   note: batteryKnown ? nil : L("macOS bu kulaklığın pilini bildirmiyor; yüzde görünmeyebilir.")))
        }

        // Another brand adapter already reads these headphones: the Fast Pair switch would change nothing.
        if model.googleFastPair == true, adapterKind == .fastPair || !adapterKind.isBrandAdapter {
            rows.append(FeatureRow(id: "fastPair", symbol: "bolt.horizontal.circle", title: L("Google Fast Pair"),
                                   value: adapterKind == .fastPair ? L("Okunuyor (deneysel)") : L("Var — Ayarlar › Markalar'dan deneysel okuma açılabilir"),
                                   badge: .experimental))
        }

        if let pairing = model.buttonSteps?.pairing?.steps ?? brand.pairingMode?.steps {
            rows.append(FeatureRow(id: "pairing", symbol: "dot.radiowaves.left.and.right", title: L("Eşleştirme modu"),
                                   value: L("Yeni cihaz eklemek için"), badge: .onDevice, steps: pairing))
        }
        return rows
    }
}

// MARK: - Model choice

enum BrandSelection {
    /// The model the user picked for these headphones always wins over what was recognised (the
    /// name, an ID, the LE Device Information): it is their correction. nil: automatic.
    static func applying(_ chosen: String?, to match: BrandMatch) -> BrandMatch {
        guard let chosen,
              let model = match.candidates.first(where: { $0.id == chosen }) ?? match.brand.model(id: chosen) else { return match }
        var m = match
        m.model = model
        m.isUserChoice = true
        return m
    }

    /// The models the user can pick from: the candidates when the name is shared, else every model
    /// of the brand (also after an exact match: the headphones may have been renamed). The shown
    /// model is always in the list.
    static func choices(for match: BrandMatch) -> [ModelProfile] {
        var list = match.candidates.isEmpty ? match.brand.models : match.candidates
        if let m = match.model, !list.contains(where: { $0.id == m.id }) { list.insert(m, at: 0) }
        return list
    }
}

extension BrandMatch.Reason {
    /// The model itself was recognised (not only the family or the brand).
    var isExact: Bool {
        switch self {
        case .modelName, .productID, .fastPairModel, .deviceInfo: return true
        case .familyName, .brandName, .vendorID, .serviceUUID: return false
        }
    }

    var explanation: String {
        switch self {
        case .modelName: return L("Bluetooth adından tanındı")
        case .familyName: return L("Bluetooth adı birkaç modelde ortak")
        case .productID: return L("Ürün kimliğinden (PnP) tanındı")
        case .fastPairModel: return L("Google Fast Pair model kimliğinden tanındı")
        case .serviceUUID: return L("Bluetooth servisinden marka tanındı, model bilinmiyor")
        case .brandName: return L("Marka adından tanındı, model bilinmiyor")
        case .vendorID: return L("Üretici kimliğinden tanındı, model bilinmiyor")
        case .deviceInfo: return L("Bluetooth LE cihaz bilgisinden tanındı")
        }
    }
}
