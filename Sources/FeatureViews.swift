import Charts
import SwiftUI

// MARK: - Helpers

/// A Bool binding that switches an optional between nil and a default value.
private func isSet<T>(_ b: Binding<T?>, _ fallback: @autoclosure @escaping () -> T) -> Binding<Bool> {
    Binding(get: { b.wrappedValue != nil }, set: { b.wrappedValue = $0 ? (b.wrappedValue ?? fallback()) : nil })
}

private func unwrap<T>(_ b: Binding<T?>, _ fallback: T) -> Binding<T> {
    Binding(get: { b.wrappedValue ?? fallback }, set: { b.wrappedValue = $0 })
}

// MARK: - Profiles tab

struct ProfilesSection: View {
    @EnvironmentObject var hp: HeadphoneController
    @EnvironmentObject var store: ProfileStore

    var body: some View {
        Section {
            ForEach(store.profiles) { p in
                HStack(spacing: 12) {
                    Image(systemName: p.symbol)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(store.activeProfileID == p.id ? .white : Color.accentColor)
                        .frame(width: 32, height: 32)
                        .background(store.activeProfileID == p.id ? AnyShapeStyle(.tint) : AnyShapeStyle(.tint.opacity(0.14)),
                                    in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(p.name).font(.body.weight(.medium))
                        Text(p.detail).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Button("Uygula") { store.apply(p) }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .accessibilityLabel(Text(verbatim: L("Uygula") + ", " + p.name))
                        .accessibilityAddTraits(store.activeProfileID == p.id ? .isSelected : [])
                    Menu {
                        Button("Düzenle…") { store.draft = ProfileDraft(profile: p, isNew: false) }
                        Button("Mevcut ayarlarla güncelle") {
                            if let i = store.profiles.firstIndex(where: { $0.id == p.id }) {
                                var c = hp.captureProfile()
                                c.id = p.id; c.name = p.name; c.symbol = p.symbol
                                store.profiles[i] = c
                            }
                        }
                        Divider()
                        Button("Sil", role: .destructive) {
                            store.profiles.removeAll { $0.id == p.id }
                            store.rules.removeAll { $0.profileID == p.id }
                        }
                    } label: { Image(systemName: "ellipsis.circle").accessibilityLabel(Text(verbatim: p.name)) }
                        .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                }
            }
            .onMove { store.profiles.move(fromOffsets: $0, toOffset: $1) }
            HStack {
                Button {
                    var p = hp.captureProfile()
                    p.name = L("Yeni profil")
                    store.draft = ProfileDraft(profile: p, isNew: true)
                } label: { Label("Mevcut ayarlardan profil oluştur", systemImage: "plus.circle.fill") }
                Spacer()
            }
        } header: {
            Text("Profiller")
        } footer: {
            Text("Bir profil; gürültü modu, ekolayzer ve Konuşarak Sohbet ayarlarını tek dokunuşta uygular. Menü çubuğundan, kısayollardan, Siri'den ve widget'lardan da kullanılabilir.")
        }
    }
}

/// The profile editor. It belongs to the window: on the Profiles tab it would close, with everything
/// typed so far, when the headphones disconnect.
struct ProfileEditorSheet: View {
    @EnvironmentObject var hp: HeadphoneController
    @EnvironmentObject var store: ProfileStore

    var body: some View {
        Color.clear.sheet(item: $store.draft) { draft in
            ProfileEditor(profile: draft.profile, isNew: draft.isNew) { store.save($0) }
                .environmentObject(hp)
        }
    }
}

struct ProfileEditor: View {
    @EnvironmentObject var hp: HeadphoneController
    @Environment(\.dismiss) private var dismiss
    @State var profile: HeadphoneProfile
    let isNew: Bool
    let onSave: (HeadphoneProfile) -> Void

    private var presets: [EqualizerPreset] {
        EqualizerPreset.choices(hp.eqPresets.isEmpty ? EqualizerPreset.xm5Defaults : hp.eqPresets, including: profile.eqPreset)
    }

    var body: some View {
        VStack(spacing: 0) {
            Form {
                Section {
                    TextField("Ad", text: $profile.name)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 6), spacing: 6) {
                        ForEach(HeadphoneProfile.symbols, id: \.self) { sym in
                            Button { profile.symbol = sym } label: {
                                Image(systemName: sym)
                                    .frame(width: 34, height: 30)
                                    .background(profile.symbol == sym ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary.opacity(0.6)),
                                                in: RoundedRectangle(cornerRadius: 7))
                                    .foregroundStyle(profile.symbol == sym ? .white : .primary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(verbatim: HeadphoneProfile.symbolName(sym)))
                            .accessibilityAddTraits(profile.symbol == sym ? .isSelected : [])
                        }
                    }
                }
                Section {
                    Toggle("Gürültü modunu ayarla", isOn: isSet($profile.noiseMode, .noiseCancelling))
                        .onChange(of: profile.noiseMode, initial: true) { _, _ in profile.fillAmbientValues() }
                    if let mode = profile.noiseMode {
                        Picker("Mod", selection: unwrap($profile.noiseMode, mode)) {
                            ForEach(ListeningMode.allCases) { Text($0.title).tag($0) }
                        }
                        if mode == .ambient {
                            LabeledContent("Ortam sesi seviyesi") {
                                HStack {
                                    Slider(value: Binding(get: { Double(profile.ambientLevel ?? 10) },
                                                          set: { profile.ambientLevel = Int($0) }), in: 1...20, step: 1)
                                    Text(verbatim: "\(profile.ambientLevel ?? 10)").monospacedDigit().frame(width: 24)
                                }
                            }
                            Toggle("Sese odaklan", isOn: unwrap($profile.focusOnVoice, false))
                        }
                    }
                }
                Section {
                    Toggle("Ekolayzeri ayarla", isOn: isSet($profile.eqPreset, Int((hp.eqPreset ?? .off).number)))
                    if let raw = profile.eqPreset {
                        Picker("Ön ayar", selection: Binding(get: { raw }, set: { profile.eqPreset = $0; profile.eqSteps = nil })) {
                            ForEach(presets) { Text($0.title).tag(Int($0.number)) }
                        }
                        if EqualizerPreset(number: UInt8(clamping: raw)).isEditable {
                            HStack {
                                Text(profile.eqSteps == nil ? L("Kulaklıktaki bantlar kullanılır.")
                                                            : L("Özel bantlar kaydedildi."))
                                    .font(.caption).foregroundStyle(.secondary)
                                Spacer()
                                Button("Şu anki bantları kaydet") {
                                    profile.eqSteps = (hp.eqHasClearBass ? [Int(hp.clearBass)] : []) + hp.eqBands.map { Int($0) }
                                }
                                .controlSize(.small)
                                .disabled(hp.state != .connected || hp.eqPreset == nil)
                            }
                        }
                    }
                }
                Section {
                    Toggle("Konuşarak Sohbet'i ayarla", isOn: isSet($profile.speakToChat, false))
                    if profile.speakToChat != nil {
                        Toggle("Konuşarak Sohbet açık", isOn: unwrap($profile.speakToChat, false))
                    }
                }
            }
            .formStyle(.grouped)
            HStack {
                Button("İptal", role: .cancel) { dismiss() }.keyboardShortcut(.cancelAction)
                Spacer()
                Button(isNew ? L("Ekle") : L("Kaydet")) {
                    onSave(profile)
                    dismiss()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(profile.name.trimmingCharacters(in: .whitespaces).isEmpty)
            }
            .padding(16)
        }
        .frame(width: 440, height: 560)
    }
}

// MARK: - Automation rules

struct RulesSection: View {
    @EnvironmentObject var store: ProfileStore

    var body: some View {
        Section {
            Toggle("Otomatik kuralları kullan", isOn: $store.automationEnabled)
                .onChange(of: store.automationEnabled) { _, _ in store.evaluateAll() }
            ForEach($store.rules) { $rule in
                HStack(spacing: 10) {
                    Image(systemName: rule.trigger.symbol)
                        .foregroundStyle(store.activeRuleIDs.last == rule.id ? Color.green : .secondary)
                        .frame(width: 22)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(rule.trigger.title)
                        if store.activeRuleIDs.last == rule.id {      // only the newest one is applied
                            Text("Şu an etkin").font(.caption).foregroundStyle(.secondary)
                        }
                        Picker("Profil", selection: $rule.profileID) {
                            ForEach(store.profiles) { Label($0.name, systemImage: $0.symbol).tag($0.id) }
                        }
                        .labelsHidden()
                        .fixedSize()
                    }
                    Spacer()
                    Toggle(rule.trigger.title, isOn: $rule.enabled).labelsHidden().toggleStyle(.switch).controlSize(.small)
                    Button(role: .destructive) {
                        store.rules.removeAll { $0.id == rule.id }
                    } label: { Image(systemName: "trash").accessibilityLabel(Text(verbatim: L("Sil") + ", " + rule.trigger.title)) }
                        .buttonStyle(.borderless)
                }
            }
            Menu {
                Button { add(.call) } label: { Label("Görüşme sırasında", systemImage: "phone.fill") }
                Button { add(.screenLocked) } label: { Label("Ekran kilitliyken", systemImage: "lock.fill") }
                Menu("Bir uygulama açıkken") {
                    ForEach(runningApps, id: \.0) { app in
                        Button(app.1) { add(.appRunning(bundleID: app.0, name: app.1)) }
                    }
                }
            } label: {
                Label("Kural ekle", systemImage: "plus.circle.fill")
            }
            .fixedSize()
            .disabled(store.profiles.isEmpty)
            Toggle("Kural bitince önceki ayarlara dön", isOn: $store.restoreAfterRule)
        } header: {
            Text("Otomatik kurallar")
        } footer: {
            Text("Örnek: görüşme başlayınca Görüşme profili uygulanır, bitince önceki ayarlar geri gelir. Görüşme, Mac'te bir uygulama mikrofonu kullandığında algılanır; ses kaydedilmez ve dinlenmez.")
        }
    }

    private var runningApps: [(String, String)] {
        NSWorkspace.shared.runningApplications
            .filter { $0.activationPolicy == .regular && $0.bundleIdentifier != Bundle.main.bundleIdentifier }
            .compactMap { app in app.bundleIdentifier.map { ($0, app.localizedName ?? $0) } }
            .sorted { $0.1.localizedCaseInsensitiveCompare($1.1) == .orderedAscending }
    }

    private func add(_ trigger: RuleTrigger) {
        let profile = trigger == .call
            ? store.profiles.first { $0.name == L("Görüşme") } ?? store.profiles[0]
            : store.profiles[0]
        store.rules.append(AutomationRule(trigger: trigger, profileID: profile.id))
    }
}

// MARK: - Statistics tab

struct BatteryStatsSection: View {
    @EnvironmentObject var hp: HeadphoneController
    @ObservedObject private var history = BatteryHistory.shared
    @State private var range = 1

    var body: some View {
        Section {
            if hp.isEarbuds, hp.batteryLeft != nil || hp.batteryRight != nil || hp.batteryCase != nil {
                HStack(spacing: 24) {
                    Spacer()
                    if let l = hp.batteryLeft { MiniGauge(title: L("Sol"), level: l) }
                    if let r = hp.batteryRight { MiniGauge(title: L("Sağ"), level: r) }
                    if let c = hp.batteryCase { MiniGauge(title: L("Kutu"), level: c) }
                    Spacer()
                }
            }
            if let est = hp.batteryEstimate {
                LabeledContent("Kalan dinleme süresi") {
                    Text(verbatim: "≈ " + durationText(hours: est.hours)).font(.body.weight(.semibold))
                }
                Text(est.measured ? L("Son kullanımınıza göre hesaplandı.")
                                  : L("Modelin pil ömrüne göre tahmin. Biraz kullandıktan sonra ölçüme dayalı hale gelir."))
                    .font(.caption).foregroundStyle(.secondary)
            } else if hp.charging {
                Label("Şarj oluyor", systemImage: "bolt.fill").foregroundStyle(.green)
            }
            Picker("Aralık", selection: $range) {
                Text("24 saat").tag(1)
                Text("7 gün").tag(7)
            }
            .pickerStyle(.segmented)
            let chart = BatteryChartData(samples: history.samples, days: range, now: Date())
            if chart.count >= 2 {
                Chart(chart.runs) { run in
                    if chart.isShort(run), let s = run.samples.last {
                        PointMark(x: .value("Zaman", s.t), y: .value("Pil", s.level))
                            .symbolSize(20)
                            .foregroundStyle(Color.accentColor)
                            .accessibilityLabel(Text(s.t, format: .dateTime.weekday(.wide).hour().minute()))
                            .accessibilityValue(Text(verbatim: percentText(s.level)))
                    } else {
                        ForEach(run.samples, id: \.t) { s in
                            AreaMark(x: .value("Zaman", s.t), y: .value("Pil", s.level), series: .value("", run.id))
                                .interpolationMethod(.monotone)
                                .foregroundStyle(.linearGradient(colors: [Color.accentColor.opacity(0.35), Color.accentColor.opacity(0.02)],
                                                                 startPoint: .top, endPoint: .bottom))
                                .accessibilityHidden(true)      // the line below reads the same values
                            LineMark(x: .value("Zaman", s.t), y: .value("Pil", s.level), series: .value("", run.id))
                                .interpolationMethod(.monotone)
                                .foregroundStyle(Color.accentColor)
                                .accessibilityLabel(Text(s.t, format: .dateTime.weekday(.wide).hour().minute()))
                                .accessibilityValue(Text(verbatim: percentText(s.level)))
                        }
                    }
                }
                .chartXScale(domain: chart.domain)
                .chartXAxis { AxisMarks(values: chart.ticks) { v in
                    AxisGridLine()
                    if let t = v.as(Date.self), chart.hasRoomForLabel(at: t) {
                        AxisValueLabel { Text(t, format: chart.labelFormat).fixedSize() }
                    } } }
                .chartYScale(domain: 0...100)
                .chartYAxis { AxisMarks(values: [0, 50, 100]) { v in
                    AxisGridLine(); AxisValueLabel { Text(verbatim: percentText(v.as(Int.self) ?? 0)) } } }
                .frame(height: 140)
            } else {
                Text("Pil geçmişi kulaklık kullanıldıkça burada görünür.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        } header: {
            Text("Pil")
        }
    }
}

struct MiniGauge: View {
    let title: String
    let level: Int
    var body: some View {
        VStack(spacing: 4) {
            Gauge(value: Double(level), in: 0...100) { EmptyView() } currentValueLabel: {
                Text(verbatim: "\(level)").font(.system(.caption, design: .rounded).weight(.semibold))
            }
            .gaugeStyle(.accessoryCircularCapacity)
            .tint(level <= 20 ? .red : .green)
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .accessibilityRepresentation { Text(verbatim: title + ", " + percentText(level)) }
    }
}

struct ListeningSection: View {
    @ObservedObject private var stats = ListeningStats.shared

    var body: some View {
        let today = stats.today
        Section {
            LabeledContent("Bugün Mac'ten dinleme", value: durationText(hours: today.playing / 3600))
            LabeledContent("Bugün kulaklık bağlı", value: durationText(hours: today.connected / 3600))
            if let v = today.avgVolume {
                LabeledContent("Ortalama Mac ses düzeyi", value: percentText(Int(v.rounded())))
            }
            Chart(stats.week) { d in
                BarMark(x: .value("Gün", d.date, unit: .day), y: .value("Dakika", d.playing / 60))
                    .foregroundStyle(Color.accentColor.gradient)
                    .cornerRadius(4)
                    .accessibilityLabel(Text(d.date, format: .dateTime.weekday(.wide)))
                    .accessibilityValue(Text(verbatim: durationText(hours: d.playing / 3600)))
            }
            .chartXAxis { AxisMarks(values: .stride(by: .day)) { _ in AxisValueLabel(format: .dateTime.weekday(.abbreviated)) } }
            .frame(height: 110)
            if let v = today.avgVolume, v > 70, today.playing > 3600 {
                Label("Uzun süre yüksek seste dinliyorsunuz. Kulak sağlığı için sesi biraz kısmanız ve ara vermeniz önerilir.",
                      systemImage: "ear.trianglebadge.exclamationmark")
                    .font(.callout).foregroundStyle(.orange)
            }
        } header: {
            Text("Dinleme alışkanlıkları")
        } footer: {
            Text("Yalnızca bu Mac'ten kulaklığa giden ses sayılır. Veriler yalnızca bu Mac'te saklanır.")
        }
    }
}

struct StatsResetSection: View {
    @State private var confirm = false
    var body: some View {
        Section {
            Button("Pil ve dinleme geçmişini sil", role: .destructive) { confirm = true }
        }
        .confirmationDialog("Tüm geçmiş silinsin mi?", isPresented: $confirm) {
            Button("Sil", role: .destructive) {
                BatteryHistory.shared.clear()
                ListeningStats.shared.clear()
            }
        }
    }
}

// MARK: - Menu bar profile chips

struct ProfileChips: View {
    @EnvironmentObject var store: ProfileStore
    var body: some View {
        if !store.profiles.isEmpty {
            ProfileChipRows(profiles: store.profiles, activeID: store.activeProfileID) { store.apply($0) }
        }
    }
}

/// Every profile in view, on as many rows as the language needs. One row that scrolled sideways hid
/// the fourth default profile in Spanish and French, with nothing to show that there was more.
struct ProfileChipRows: View {
    let profiles: [HeadphoneProfile]
    let activeID: UUID?
    let apply: (HeadphoneProfile) -> Void

    /// Four rows and half of the fifth: with more profiles than that the rows scroll, so that the
    /// menu still fits the screen, and the cut row shows that there is more.
    static let maxHeight: CGFloat = 128

    var body: some View {
        ScrollView(.vertical) {
            FlowLayout(spacing: 6) {
                ForEach(profiles) { p in
                    Button { apply(p) } label: { ProfileChip(profile: p, on: activeID == p.id) }
                        .buttonStyle(.plain)
                        .help(p.name)
                        .accessibilityAddTraits(activeID == p.id ? .isSelected : [])
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(maxHeight: Self.maxHeight)
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct ProfileChip: View {
    let profile: HeadphoneProfile
    let on: Bool
    var body: some View {
        Label(profile.name, systemImage: profile.symbol)
            .font(.caption.weight(.medium))
            .lineLimit(1)
            .padding(.horizontal, 9).padding(.vertical, 5)
            .background(on ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary.opacity(0.7)), in: Capsule())
            .foregroundStyle(on ? .white : .primary)
    }
}

// MARK: - Onboarding

struct OnboardingView: View {
    @EnvironmentObject var hp: HeadphoneController
    @Binding var done: Bool
    @State private var page = 0

    var body: some View {
        VStack(spacing: 0) {
            Group {
                switch page {
                case 0: welcome
                case 1: pairing
                default: tips
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(28)
            HStack {
                HStack(spacing: 6) {
                    ForEach(0..<3) { i in
                        Circle().fill(i == page ? Color.accentColor : Color.secondary.opacity(0.3)).frame(width: 7, height: 7)
                    }
                }
                .accessibilityHidden(true)
                Spacer()
                PrivacyPolicyLink().font(.caption)
                if page > 0 { Button("Geri") { withAnimation { page -= 1 } } }
                Button(page == 2 ? L("Başla") : L("Devam")) {
                    if page == 2 { done = true } else { withAnimation { page += 1 } }
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
            .padding(20)
        }
        .frame(width: 480, height: 470)
    }

    private var welcome: some View {
        VStack(spacing: 16) {
            Image(nsImage: NSApp.applicationIconImage).resizable().frame(width: 96, height: 96).accessibilityHidden(true)
            Text(verbatim: AppInfo.displayName).font(.largeTitle.weight(.bold))
            Text("Kulaklık ayarlarınız artık Mac'inizde.")
                .font(.title3).foregroundStyle(.secondary).multilineTextAlignment(.center)
            VStack(alignment: .leading, spacing: 10) {
                Feature(symbol: "person.wave.2.fill", text: L("Gürültü engelleme, ortam sesi ve ekolayzer"))
                Feature(symbol: "slider.horizontal.3", text: L("Profiller ve otomatik kurallar"))
                Feature(symbol: "laptopcomputer.and.iphone", text: L("Sesi cihazlar arasında tek tıkla taşıma"))
                Feature(symbol: "square.grid.2x2.fill", text: L("Widget'lar, Denetim Merkezi, Kısayollar ve Siri"))
            }
            .padding(.top, 6)
            Text("WH-1000XM5 gerçek cihazda test edildi (son deneme: 1.8 sürümü, Aralık 2026). Diğer modeller deneysel.")
                .font(.caption).foregroundStyle(.tertiary).multilineTextAlignment(.center)
        }
    }

    private var pairing: some View {
        VStack(spacing: 16) {
            Image(systemName: "dot.radiowaves.left.and.right").font(.system(size: 52)).foregroundStyle(.tint).accessibilityHidden(true)
            Text("Kulaklığı eşleştirin").font(.title.weight(.bold))
            Text("Kulaklık önce macOS Bluetooth ayarlarından eşleştirilmiş olmalı. Ardından uygulama kulaklığı kendiliğinden bulur ve bağlanır. İlk bağlantıda macOS Bluetooth izni ister; izin verin.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
            Button {
                if let url = URL(string: "x-apple.systempreferences:com.apple.BluetoothSettings") { NSWorkspace.shared.open(url) }
            } label: { Label("Bluetooth Ayarlarını Aç", systemImage: "gear") }
            .controlSize(.large)
            Group {
                if hp.state == .connected {
                    Label(String(format: L("%@ bağlandı"), hp.deviceName), systemImage: "checkmark.circle.fill").foregroundStyle(.green)
                } else if let d = hp.audioDevices.first {
                    Label(String(format: L("%@ bulundu"), d.name ?? L("Kulaklık")), systemImage: "checkmark.circle").foregroundStyle(.green)
                } else {
                    Label("Henüz eşleştirilmiş kulaklık bulunamadı.", systemImage: "magnifyingglass").foregroundStyle(.secondary)
                }
            }
            .font(.callout)
            Text("Telefondaki kulaklık uygulaması açıksa bağlantıyı engelleyebilir; kapatın.")
                .font(.caption).foregroundStyle(.tertiary).multilineTextAlignment(.center)
        }
    }

    private var tips: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Hızlı ipuçları").font(.title.weight(.bold)).frame(maxWidth: .infinity)
            Feature(symbol: "menubar.rectangle", text: L("Menü çubuğundaki simgeye tıklayarak mod, ekolayzer ve profilleri anında değiştirin."))
            Feature(symbol: "keyboard", text: String(format: L("%@ ile modlar arasında geçin. Ayarlar'dan başka kısayollar da ekleyebilirsiniz."),
                                                     hp.hotkeys[.cycleMode]?.display ?? "⌃⌥⌘N"))
            Feature(symbol: "square.grid.2x2", text: L("Masaüstüne widget ekleyin; macOS 26'da Denetim Merkezi'ne düğme de ekleyebilirsiniz."))
            Feature(symbol: "waveform", text: L("Kısayollar uygulamasında veya Siri'ye \"Headphone Dial pil durumu\" diyerek kullanın."))
            Feature(symbol: "play.rectangle", text: L("Kulaklığınız yanınızda değilse Demo moduyla her şeyi deneyebilirsiniz."))
        }
    }
}

private struct Feature: View {
    let symbol: String
    let text: String
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol).font(.system(size: 17, weight: .semibold)).foregroundStyle(.tint).frame(width: 26)
                .accessibilityHidden(true)
            Text(text).fixedSize(horizontal: false, vertical: true)
        }
    }
}
