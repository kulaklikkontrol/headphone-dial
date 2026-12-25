import AppIntents
import Foundation

// App Intents: Shortcuts, Siri, Spotlight, widget buttons and Control Center.
// Compiled into the app and the widget extension. In the app they act directly; in the
// extension they forward to the running app (see CommandChannel). Only the app's copies are
// discoverable in Shortcuts.


// MARK: - Parameter types

enum NoiseModeOption: String, AppEnum {
    case noiseCancelling, ambient, off

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Gürültü modu"
    static let caseDisplayRepresentations: [NoiseModeOption: DisplayRepresentation] = [
        .noiseCancelling: DisplayRepresentation(title: "Gürültü Engelleme", image: .init(systemName: "person.wave.2.fill")),
        .ambient: DisplayRepresentation(title: "Ortam Sesi", image: .init(systemName: "ear.fill")),
        .off: DisplayRepresentation(title: "Kapalı", image: .init(systemName: "circle.slash")),
    ]
}

struct ProfileEntity: AppEntity {
    let id: UUID
    let name: String
    let symbol: String

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Profil"
    static let defaultQuery = ProfileQuery()
    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)", image: .init(systemName: symbol))
    }

    init(_ p: ProfileSummary) { id = p.id; name = p.name; symbol = p.symbol }
}

struct ProfileQuery: EntityQuery, EntityStringQuery {
    func entities(for identifiers: [UUID]) async throws -> [ProfileEntity] {
        WidgetSnapshot.load().selectableProfiles.filter { identifiers.contains($0.id) }.map(ProfileEntity.init)
    }
    func suggestedEntities() async throws -> [ProfileEntity] {
        WidgetSnapshot.load().selectableProfiles.map(ProfileEntity.init)
    }
    func entities(matching string: String) async throws -> [ProfileEntity] {
        WidgetSnapshot.load().selectableProfiles
            .filter { $0.name.localizedCaseInsensitiveContains(string) }.map(ProfileEntity.init)
    }
}

struct EqPresetEntity: AppEntity {
    let id: Int
    let title: String

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Ekolayzer ön ayarı"
    static let defaultQuery = EqPresetQuery()
    var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(title)") }
}

struct EqPresetQuery: EntityQuery, EntityStringQuery {
    private func all() -> [EqPresetEntity] {
        WidgetSnapshot.load().eqPresets.map { EqPresetEntity(id: $0.id, title: $0.title) }
    }
    func entities(for identifiers: [Int]) async throws -> [EqPresetEntity] {
        all().filter { identifiers.contains($0.id) }
    }
    func suggestedEntities() async throws -> [EqPresetEntity] { all() }
    func entities(matching string: String) async throws -> [EqPresetEntity] {
        all().filter { $0.title.localizedCaseInsensitiveContains(string) }
    }
}

// MARK: - Intents

struct SetNoiseModeIntent: AppIntent {
    static let title: LocalizedStringResource = "Gürültü modunu ayarla"
    static let description = IntentDescription("Kulaklığı gürültü engelleme, ortam sesi veya kapalı moda geçirir.")
    #if WIDGET_EXTENSION
    static let isDiscoverable = false
    #endif

    @Parameter(title: "Mod") var mode: NoiseModeOption

    init() {}
    init(mode: NoiseModeOption) { self.mode = mode }

    static var parameterSummary: some ParameterSummary { Summary("Gürültü modunu \(\.$mode) yap") }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await CommandChannel.send(.setMode(mode.rawValue))
        return .result()
    }
}

struct CycleNoiseModeIntent: AppIntent {
    static let title: LocalizedStringResource = "Gürültü modunu değiştir"
    static let description = IntentDescription("Gürültü engelleme → Ortam sesi → Kapalı arasında geçer.")
    #if WIDGET_EXTENSION
    static let isDiscoverable = false
    #endif

    @MainActor
    func perform() async throws -> some IntentResult {
        try await CommandChannel.send(.cycleMode)
        return .result()
    }
}

struct SetNoiseCancellingIntent: SetValueIntent {
    static let title: LocalizedStringResource = "Gürültü engellemeyi aç / kapat"
    static let description = IntentDescription("Açıkken gürültü engelleme, kapalıyken ortam sesi kullanılır.")
    #if WIDGET_EXTENSION
    static let isDiscoverable = false
    #endif

    @Parameter(title: "Gürültü engelleme") var value: Bool

    @MainActor
    func perform() async throws -> some IntentResult {
        try await CommandChannel.send(.setNoiseCancelling(value))
        return .result()
    }
}

struct SetAmbientLevelIntent: AppIntent {
    static let title: LocalizedStringResource = "Ortam sesi seviyesini ayarla"
    #if WIDGET_EXTENSION
    static let isDiscoverable = false
    #endif

    @Parameter(title: "Seviye", inclusiveRange: (1, 20)) var level: Int

    static var parameterSummary: some ParameterSummary { Summary("Ortam sesi seviyesini \(\.$level) yap") }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await CommandChannel.send(.setAmbientLevel(level))
        return .result()
    }
}

struct ApplyProfileIntent: AppIntent {
    static let title: LocalizedStringResource = "Profili uygula"
    static let description = IntentDescription("Kayıtlı bir profilin mod, ekolayzer ve Konuşarak Sohbet ayarlarını uygular.")
    #if WIDGET_EXTENSION
    static let isDiscoverable = false
    #endif

    @Parameter(title: "Profil") var profile: ProfileEntity

    init() {}
    init(profile: ProfileEntity) { self.profile = profile }

    static var parameterSummary: some ParameterSummary { Summary("\(\.$profile) profilini uygula") }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await CommandChannel.send(.applyProfile(profile.id))
        return .result()
    }
}

struct SetEqualizerIntent: AppIntent {
    static let title: LocalizedStringResource = "Ekolayzer ön ayarını seç"
    #if WIDGET_EXTENSION
    static let isDiscoverable = false
    #endif

    @Parameter(title: "Ön ayar") var preset: EqPresetEntity

    static var parameterSummary: some ParameterSummary { Summary("Ekolayzeri \(\.$preset) yap") }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await CommandChannel.send(.setEqPreset(preset.id))
        return .result()
    }
}

struct SetSpeakToChatIntent: AppIntent {
    static let title: LocalizedStringResource = "Konuşarak Sohbet'i ayarla"
    #if WIDGET_EXTENSION
    static let isDiscoverable = false
    #endif

    @Parameter(title: "Etkin") var enabled: Bool

    static var parameterSummary: some ParameterSummary { Summary("Konuşarak Sohbet: \(\.$enabled)") }

    @MainActor
    func perform() async throws -> some IntentResult {
        try await CommandChannel.send(.setSpeakToChat(enabled))
        return .result()
    }
}

struct PlayOnMacIntent: AppIntent {
    static let title: LocalizedStringResource = "Sesi Mac'e al"
    static let description = IntentDescription("Kulaklık başka bir cihazdan çalıyorsa sesi bu Mac'e geçirir.")
    #if WIDGET_EXTENSION
    static let isDiscoverable = false
    #endif

    @MainActor
    func perform() async throws -> some IntentResult {
        try await CommandChannel.send(.playOnMac)
        return .result()
    }
}

struct GetBatteryIntent: AppIntent {
    static let title: LocalizedStringResource = "Kulaklık pilini öğren"
    static let description = IntentDescription("Kulaklığın pil seviyesini yüzde olarak verir.")
    #if WIDGET_EXTENSION
    static let isDiscoverable = false
    #endif

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        var s = WidgetSnapshot.current()
        if CommandChannel.appHandler != nil {
            // The app keeps the snapshot current. After a cold launch the connection takes up to 5 s and
            // the level a moment more.
            for wait in 0..<32 {
                if s.connected ? s.battery != nil : wait >= 20 { break }
                try await Task.sleep(nanoseconds: 250_000_000)
                s = WidgetSnapshot.current()
            }
        }
        let level = try s.batteryLevel()
        let text: String
        if s.earbuds, let l = s.left, let r = s.right {
            text = String(format: String(localized: "Sol %%%d, sağ %%%d"), l, r)
                + (s.caseLevel.map { String(format: String(localized: ", kutu %%%d"), $0) } ?? "")
        } else {
            text = String(format: String(localized: "%@ pili %%%d"), s.deviceName, level)
        }
        return .result(value: level, dialog: "\(text)")
    }
}

#if !WIDGET_EXTENSION
struct HeadphoneShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: CycleNoiseModeIntent(),
                    phrases: ["\(.applicationName) ile gürültü modunu değiştir",
                              "\(.applicationName) modu değiştir"],
                    shortTitle: "Modu değiştir", systemImageName: "person.wave.2.fill")
        AppShortcut(intent: SetNoiseModeIntent(),
                    phrases: ["\(.applicationName) ile \(\.$mode) moduna geç",
                              "\(.applicationName) \(\.$mode)"],
                    shortTitle: "Gürültü modu", systemImageName: "ear.fill")
        AppShortcut(intent: GetBatteryIntent(),
                    phrases: ["\(.applicationName) pil durumu",
                              "\(.applicationName) ile kulaklık pilini söyle"],
                    shortTitle: "Pil durumu", systemImageName: "battery.75percent")
        AppShortcut(intent: ApplyProfileIntent(),
                    phrases: ["\(.applicationName) ile \(\.$profile) profilini uygula",
                              "\(.applicationName) \(\.$profile)"],
                    shortTitle: "Profili uygula", systemImageName: "slider.horizontal.3")
        AppShortcut(intent: PlayOnMacIntent(),
                    phrases: ["\(.applicationName) ile sesi Mac'e al"],
                    shortTitle: "Sesi Mac'e al", systemImageName: "laptopcomputer")
    }
}
#endif
