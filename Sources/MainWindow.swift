import SwiftUI
import AppKit

// MARK: - Appearance

enum AppAppearance: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: return L("Sistem")
        case .light: return L("Açık (görünüm)")   // "Açık" alone is "On"; tr.lproj maps this one back
        case .dark: return L("Koyu")
        }
    }
    var symbol: String {
        switch self {
        case .system: return "circle.lefthalf.filled"
        case .light: return "sun.max.fill"
        case .dark: return "moon.fill"
        }
    }
    /// Applies to every window, including the menu bar panel.
    func apply() {
        switch self {
        case .system: NSApp.appearance = nil
        case .light: NSApp.appearance = NSAppearance(named: .aqua)
        case .dark: NSApp.appearance = NSAppearance(named: .darkAqua)
        }
    }
}

// MARK: - Main window

enum MainTab: String, CaseIterable, Identifiable {
    case sound, device, controls, devices, profiles, stats, settings
    var id: String { rawValue }
    var title: String {
        switch self {
        case .sound: return L("Ses")
        case .device: return L("Kulaklık")
        case .controls: return L("Kontroller")
        case .devices: return L("Cihazlar")
        case .profiles: return L("Profiller")
        case .stats: return L("İstatistik")
        case .settings: return L("Ayarlar")
        }
    }
    var symbol: String {
        switch self {
        case .sound: return "waveform"
        case .device: return "info.circle"
        case .controls: return "hand.tap"
        case .devices: return "laptopcomputer.and.iphone"
        case .profiles: return "slider.horizontal.3"
        case .stats: return "chart.xyaxis.line"
        case .settings: return "gearshape"
        }
    }

    /// The tab on screen: the last chosen one, or Sound when the connected headphones do not have it.
    static func shown(_ chosen: MainTab, for caps: HeadphoneCapabilities) -> MainTab {
        visible(for: caps).contains(chosen) ? chosen : .sound
    }

    /// Tabs whose controls the connected headphones can actually use; the rest stay hidden.
    static func visible(for caps: HeadphoneCapabilities) -> [MainTab] {
        allCases.filter { tab in
            switch tab {
            case .sound, .stats, .settings: return true
            case .device: return caps.controlLevel != .full
            case .controls: return !caps.isDisjoint(with: [.speakToChat, .buttons])
            case .devices: return caps.contains(.multipoint)
            case .profiles: return caps.controlLevel == .full
            }
        }
    }
}

struct MainView: View {
    @EnvironmentObject var hp: HeadphoneController
    @AppStorage("selectedTab") private var tab: MainTab = .sound
    @AppStorage("onboardingDone") private var onboardingDone = false

    var body: some View {
        VStack(spacing: 0) {
            if hp.state == .connected {
                HeroHeader()
                    .padding(.horizontal, 16)
                    .padding(.top, 34)      // room for the traffic lights (hidden title bar)
                    .padding(.bottom, 12)
                if hp.isDemo {
                    DemoBanner()
                        .padding(.horizontal, 16)
                        .padding(.bottom, 8)
                }
                TabBar(selection: Binding(get: { MainTab.shown(tab, for: hp.capabilities) }, set: { tab = $0 }),
                       tabs: MainTab.visible(for: hp.capabilities))
                    .padding(.horizontal, 16)
                    .padding(.bottom, 4)
                Form {
                    switch MainTab.shown(tab, for: hp.capabilities) {
                    case .sound:
                        UniversalHandoffSection()
                        if hp.controlLevel == .basic { BasicControlsSection() }
                        if hp.has(.noiseControl) { AmbientSection() }
                        else if let match = hp.brandMatch, let model = match.model, model.hasNoiseControl {
                            BrandModesSection(match: match, model: model)
                        }
                        if hp.has(.equalizer) { EqualizerSection() }
                        if hp.has(.soundQuality) { SoundQualitySection() }
                    case .device:
                        DeviceIdentitySection()
                        if let match = hp.brandMatch { FeatureMatrixSection(match: match) }
                        VendorDataSection()
                        DeviceSettingsSection()
                    case .controls:
                        SpeakToChatSection()
                        ControlsSection()
                    case .devices:
                        DevicesSection()
                    case .profiles:
                        ProfilesSection()
                        RulesSection()
                    case .stats:
                        BatteryStatsSection()
                        ListeningSection()
                        StatsResetSection()
                    case .settings:
                        if hp.controlLevel == .full {
                            DeviceIdentitySection()
                            DeviceSettingsSection()
                        }
                        SystemSection()
                        AppSection()
                        BrandsSettingsSection()
                        TipJarSection()
                        DiagnosticsSection()
                        AboutSection()
                    }
                }
                .formStyle(.grouped)
                .scrollContentBackground(.hidden)
                .animation(.easeInOut(duration: 0.15), value: tab)
            } else {
                DisconnectedView()
            }
        }
        .background(WindowBackground())
        .brandTint(hp.brandMatch)
        .frame(minWidth: 520, idealWidth: 560, minHeight: 600, idealHeight: 820)
        .sheet(isPresented: Binding(get: { !onboardingDone }, set: { if !$0 { onboardingDone = true } })) {
            OnboardingView(done: $onboardingDone).environmentObject(hp)
        }
        .background {
            // A second sheet on the same view would replace the first one.
            Color.clear.sheet(isPresented: Binding(get: { onboardingDone && hp.welcomeMatch != nil },
                                                   set: { if !$0 { hp.markWelcomed() } })) {
                BrandWelcomeView().environmentObject(hp)
            }
        }
        .background(ProfileEditorSheet())
        .onOpenURL { _ in }
    }
}

struct WindowBackground: View {
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        LinearGradient(colors: scheme == .dark
                       ? [Color(white: 0.11), Color(white: 0.08)]
                       : [Color(white: 0.97), Color(white: 0.93)],
                       startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()
    }
}

// MARK: - Header card

struct HeroHeader: View {
    @EnvironmentObject var hp: HeadphoneController
    @Environment(\.colorScheme) private var scheme

    private var symbol: String {
        if hp.state != .connected { return "headphones.slash" }
        if hp.adapterKind != .sony, let form = hp.brandMatch?.model?.form { return form.symbol }
        return hp.deviceSymbol
    }

    private var accent: Color { hp.brandMatch?.accent(scheme) ?? .accentColor }

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(.white.opacity(scheme == .dark ? 0.08 : 0.55))
                    .frame(width: 64, height: 64)
                Image(systemName: symbol)
                    .font(.system(size: 30, weight: .medium))
                    .foregroundStyle(.tint)
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                if hp.state == .connected { BrandEyebrowRow() }
                DeviceNameText(name: hp.shownDeviceName)
                HStack(spacing: 6) {
                    StatusDot(state: hp.state)
                    if hp.state == .connected {
                        if let codec = hp.codec { Tag(text: codec.title) }
                        if let mode = hp.noiseMode {
                            Label(mode.title, systemImage: mode.symbol)
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                                .labelStyle(.titleAndIcon)
                                .lineLimit(1)
                        }
                    }
                }
            }
            Spacer(minLength: 8)
            if hp.state == .connected { HeadphoneBatteries() }
        }
        .padding(16)
        .background {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(LinearGradient(colors: [accent.opacity(scheme == .dark ? 0.32 : 0.20),
                                              accent.opacity(scheme == .dark ? 0.10 : 0.06)],
                                     startPoint: .topLeading, endPoint: .bottomTrailing))
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(.white.opacity(scheme == .dark ? 0.08 : 0.6), lineWidth: 1)
        }
    }
}

struct BatteryRing: View {
    let level: Int
    let charging: Bool
    var size: CGFloat = 52
    private var color: Color { charging ? .green : (level <= 20 ? .red : (level <= 40 ? .orange : .green)) }

    var body: some View {
        ZStack {
            Circle().stroke(.primary.opacity(0.1), lineWidth: size < 46 ? 4 : 5)
            Circle()
                .trim(from: 0, to: CGFloat(max(2, level)) / 100)
                .stroke(color, style: StrokeStyle(lineWidth: size < 46 ? 4 : 5, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: -1) {
                if charging {
                    Image(systemName: "bolt.fill").font(.system(size: 9, weight: .bold)).foregroundStyle(.green)
                }
                Text(verbatim: percentText(level)).font(.system(size: size < 46 ? 11 : 13, weight: .semibold, design: .rounded).monospacedDigit())
            }
        }
        .frame(width: size, height: size)
        .help(charging ? L("Şarj oluyor") : L("Pil seviyesi"))
        .accessibilityRepresentation {
            Text(verbatim: [L("Pil seviyesi"), percentText(level), charging ? L("Şarj oluyor") : nil].compactMap { $0 }.joined(separator: ", "))
        }
    }
}

// MARK: - Tabs

struct TabBar: View {
    @Binding var selection: MainTab
    var tabs: [MainTab] = MainTab.allCases
    @Namespace private var ns

    /// Each tab is as wide as its title: equal widths cut the long ones (Einstellungen, Impostazioni).
    var body: some View {
        ViewThatFits(in: .horizontal) {
            row(padding: 12)
            row(padding: 7)
            row(padding: 3)
        }
        .padding(4)
        .background(.primary.opacity(0.06), in: Capsule())
    }

    private func row(padding: CGFloat) -> some View {
        HStack(spacing: 0) {
            ForEach(tabs) { t in
                let selected = selection == t
                if t != tabs.first { Spacer(minLength: 0) }
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.85)) { selection = t }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: t.symbol).font(.system(size: 11, weight: .semibold))
                        Text(t.title).font(.system(size: 11.5, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                    }
                    .padding(.horizontal, padding)
                    .padding(.vertical, 7)
                    .foregroundStyle(selected ? AnyShapeStyle(.white) : AnyShapeStyle(.secondary))
                    .background {
                        if selected {
                            Capsule().fill(.tint).matchedGeometryEffect(id: "tab", in: ns)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
    }
}

// MARK: - Disconnected

struct DisconnectedView: View {
    @EnvironmentObject var hp: HeadphoneController

    var body: some View {
        VStack(spacing: 18) {
            if hp.isDemo { DemoBanner().padding(.top, 20) }     // below the traffic lights
            Spacer()
            if hp.state == .connecting || hp.state == .searching {
                ProgressView().controlSize(.large)
                Text("Kulaklığa bağlanılıyor…")
                    .font(.headline).foregroundStyle(.secondary)
                if hp.state == .connecting {
                    Button("Vazgeç") { hp.disconnect() }
                        .controlSize(.small)
                }
            } else {
                ZStack {
                    Circle().fill(.primary.opacity(0.05)).frame(width: 110, height: 110)
                    Image(systemName: hp.deviceSymbol)
                        .font(.system(size: 46, weight: .light))
                        .foregroundStyle(.secondary)
                }
                .accessibilityHidden(true)
                VStack(spacing: 6) {
                    Text(hp.deviceName).font(.title3.weight(.semibold))
                    if case .disconnected(let reason) = hp.state, let reason {
                        Text(reason)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: 320)
                    }
                }
                VStack(spacing: 8) {
                    if hp.isDemo {
                        // The demo's headphones only: the real ones stay untouched until the demo ends.
                        Button { hp.playOnMac() } label: {
                            Label("Sesi Mac'e al", systemImage: "laptopcomputer").frame(minWidth: 240)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                    } else {
                        ForEach(hp.audioDevices, id: \.addressString) { d in
                            Button {
                                hp.connect(d)
                            } label: {
                                Label(String(format: L("%@ cihazına bağlan"), d.name ?? L("Kulaklık")), systemImage: "link")
                                    .frame(minWidth: 240)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                        }
                    }
                    if hp.canHandOffAudio {
                        Toggle(L("Mac'te ses başlayınca kulaklığa geç"), isOn: hp.autoPullBinding)
                            .toggleStyle(.switch)
                            .controlSize(.small)
                            .padding(.top, 4)
                    }
                    HStack(spacing: 16) {
                        if !hp.isDemo { Button("Yeniden tara") { hp.autoConnect() } }
                        BrandDemoMenu()
                        DiagnosticsExportMenu()
                    }
                    .buttonStyle(.link)
                    .padding(.top, 2)
                }
            }
            Spacer()
            Text("Yalnız Sony WH-1000XM5 gerçek cihazda test edildi. Diğer Sony modelleri ve 54 marka (Apple, Bose, Samsung, JBL, Sennheiser ve diğerleri) deneysel: bağlantı, sesi Mac'e alma, macOS bildiriyorsa pil ve markaya özel bilgi ekranı. Telefondaki kulaklık uygulaması açıksa bağlantıyı engelleyebilir.")
                .multilineTextAlignment(.center)
                .frame(maxWidth: 380)
                .font(.caption).foregroundStyle(.tertiary)
            PrivacyPolicyLink()
                .font(.caption)
                .padding(.bottom, 14)
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct PrivacyPolicyLink: View {
    var body: some View {
        if let url = URL(string: "https://kulaklikkontrol.github.io/privacy.html") {
            Link(destination: url) { Label("Gizlilik politikası", systemImage: "hand.raised") }
        }
    }
}

// MARK: - Settings tab extras

struct AboutSection: View {
    @EnvironmentObject var hp: HeadphoneController
    @State private var showLog = false

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }

    private static let thirdPartyNotices: String? = {
        guard let url = Bundle.main.url(forResource: "ThirdPartyNotices", withExtension: "txt") else { return nil }
        return try? String(contentsOf: url, encoding: .utf8)
    }()

    var body: some View {
        Section {
            LabeledContent("Uygulama sürümü", value: version)
            if let fw = hp.firmware {
                LabeledContent("Kulaklık yazılımı", value: fw)
            }
            if let codec = hp.codec {
                LabeledContent("Ses kodeği", value: codec.title)
            }
            if let notices = Self.thirdPartyNotices {
                DisclosureGroup("Açık kaynak bildirimleri") {
                    Text(verbatim: notices)
                        .font(.caption)
                        .textSelection(.enabled)
                }
            }
            PrivacyPolicyLink()
            DisclosureGroup("Gelişmiş: bağlantı günlüğü", isExpanded: $showLog) {
                LogView()
            }
        } header: {
            Text("Hakkında")
        }
    }
}

struct DemoBanner: View {
    @EnvironmentObject var hp: HeadphoneController
    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "play.rectangle.fill").foregroundStyle(.orange).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 1) {
                Text("Demo modu").font(.callout.weight(.semibold))
                Text(verbatim: hp.demoNote ?? L("Örnek verilerle çalışır; kulaklığa komut gönderilmez."))
                    .font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Button("Demodan çık") { hp.stopDemo() }
                .controlSize(.small)
        }
        .padding(10)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}
