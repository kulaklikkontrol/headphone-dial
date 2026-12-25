import Foundation

/// The raw values are stored in profiles and exchanged with the widget and Shortcuts.
enum ListeningMode: String, Codable, CaseIterable, Identifiable {
    case noiseCancelling = "noiseCancelling"
    case ambient = "ambient"
    case off = "off"

    var id: String { rawValue }
    var title: String { L(presentation.label) }
    var symbol: String { presentation.icon }

    private var presentation: (label: String, icon: String) {
        switch self {
        case .noiseCancelling: ("Gürültü Engelleme", "person.wave.2.fill")
        case .ambient: ("Ortam Sesi", "ear.fill")
        case .off: ("Kapalı", "circle.slash")
        }
    }
}

/// Preset numbers come from the headphone and are kept as-is in profiles and widget commands.
struct EqualizerPreset: Hashable, Identifiable {
    let number: UInt8
    var id: UInt8 { number }
    var isEditable: Bool { number >= Self.manual.number }

    static let off = Self(number: 0)
    static let manual = Self(number: 0xa0)
    static let xm5Defaults: [Self] = [.off] + (0x10...0x17).map(Self.init(number:)) + customDefaults
    static let xm6Defaults: [Self] = [.off] + (0x30...0x33).map(Self.init(number:)) + customDefaults
    private static let customDefaults = [manual, Self(number: 0xa1), Self(number: 0xa2)]

    /// The menu choices for a saved preset. One the connected headphones do not list (the profile was made
    /// with other headphones) stays in the menu: a picker without its selection shows nothing.
    static func choices(_ presets: [Self], including saved: Int?) -> [Self] {
        guard let saved, let number = UInt8(exactly: saved), !presets.contains(Self(number: number)) else { return presets }
        return presets + [Self(number: number)]
    }

    /// The preset "Edit" switches to: Manual, else the first one with bands of its own.
    static func editable(in presets: [Self]) -> Self {
        presets.contains(manual) ? manual : presets.first(where: \.isEditable) ?? manual
    }

    // Labels belong to the app; unsupported IDs still get a display name.
    private static let names: [UInt8: String] = [
        0x00: "Kapalı", 0x01: "Rock", 0x02: "Pop", 0x03: "Jazz", 0x04: "Dance", 0x05: "EDM",
        0x06: "R&B/Hip-Hop", 0x07: "Akustik", 0x10: "Parlak", 0x11: "Heyecanlı", 0x12: "Yumuşak",
        0x13: "Rahat", 0x14: "Vokal", 0x15: "Tiz Artırma", 0x16: "Bas Artırma", 0x17: "Konuşma",
        0x30: "Güçlü", 0x31: "Net", 0x32: "Sert", 0x33: "Hafif", 0xa0: "Manuel", 0xff: "Manuel"
    ]

    var title: String {
        if let name = Self.names[number] { return L(name) }
        if (0xa1...0xa9).contains(number) {
            return String(format: L("Özel %d"), Int(number - Self.manual.number))
        }
        return String(format: "EQ %02X", number)
    }
}

// These values are menu choices. The wire values for each generation live in SonyFeatures.
enum ConversationSensitivity: String, CaseIterable, Identifiable {
    case auto = "Otomatik"
    case high = "Yüksek"
    case low = "Düşük"

    var id: Self { self }
    var title: String { L(rawValue) }
}

enum ConversationResumeDelay: String, CaseIterable, Identifiable {
    case short = "Kısa (~5 sn)"
    case standard = "Standart (~15 sn)"
    case long = "Uzun (~30 sn)"
    case off = "Otomatik kapanmasın"

    var id: Self { self }
    var title: String { L(rawValue) }
}

enum RemovalShutdown: String, CaseIterable, Identifiable {
    case off = "Kapalı"
    case whenTakenOff = "Çıkarıldığında kapan"

    var id: Self { self }
    var title: String { L(rawValue) }
}

enum TapShortcut: String, CaseIterable, Identifiable {
    case off = "Kapalı"
    case spotify = "Spotify Tap"

    var id: Self { self }
    var title: String { L(rawValue) }
}

enum ListeningButtonCycle: String, CaseIterable, Identifiable {
    case allModes = "NC → Ortam → Kapalı"
    case cancellingAndAmbient = "NC ↔ Ortam"
    case cancellingAndOff = "NC ↔ Kapalı"
    case ambientAndOff = "Ortam ↔ Kapalı"

    var id: Self { self }
    var title: String { L(rawValue) }
}

/// Assignment for the earlier generation's configurable hardware button.
enum LegacyButtonAssignment: String, CaseIterable, Identifiable {
    case ambientControl = "Ortam sesi kontrolü"
    case google = "Google Asistan"
    case alexa = "Amazon Alexa"

    var id: Self { self }
    var title: String { L(rawValue) }
}

enum AssistantChoice: String, CaseIterable, Identifiable {
    case off = "Kullanma"
    case mobile = "Cihazın asistanı (Siri)"
    case google = "Google Asistan"
    case alexa = "Amazon Alexa"

    var id: Self { self }
    var title: String { L(rawValue) }
}

enum PlaybackCodec: String {
    case unknown = "Bilinmiyor"
    case sbc = "SBC"
    case aac = "AAC"
    case ldac = "LDAC"
    case aptx = "aptX"
    case aptxHD = "aptX HD"
    case lc3 = "LC3"

    var title: String { self == .unknown ? L(rawValue) : rawValue }
}
