import SwiftUI
import IOBluetooth
import StoreKit

// MARK: - Main window

struct HeaderView: View {
    @EnvironmentObject var hp: HeadphoneController

    private var symbol: String {
        if hp.state == .connected, hp.adapterKind != .sony, let form = hp.brandMatch?.model?.form { return form.symbol }
        return hp.deviceSymbol
    }

    var body: some View {
        HStack(spacing: 10) {
            ZStack {
                Circle().fill(.tint.opacity(0.15)).frame(width: 54, height: 54)
                Image(systemName: symbol).font(.system(size: 26, weight: .medium)).foregroundStyle(.tint)
            }
            .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                if hp.state == .connected { BrandEyebrowRow() }
                DeviceNameText(name: hp.state == .connected ? hp.shownDeviceName : hp.deviceName, weight: .semibold)
                // The panel is narrow and some languages are long: what does not fit goes to a second line.
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { status; timeLeft }
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 8) { status }
                        timeLeft
                    }
                }
                if hp.state == .connected, HeadphoneBatteries.hasBuds(hp) { HeadphoneBatteries(compact: true) }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if hp.state == .connected, !HeadphoneBatteries.hasBuds(hp) { HeadphoneBatteries(compact: true) }
        }
    }

    @ViewBuilder private var status: some View {
        StatusDot(state: hp.state)
        if let codec = hp.codec { Tag(text: codec.title) }
    }

    @ViewBuilder private var timeLeft: some View {
        if let est = hp.batteryEstimate {
            Text(verbatim: "≈ " + durationText(hours: est.hours)).font(.caption).foregroundStyle(.secondary).lineLimit(1).fixedSize()
        }
    }
}

struct StatusDot: View {
    let state: HeadphoneController.ConnectionState
    var body: some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(label).font(.caption).foregroundStyle(.secondary).lineLimit(1).fixedSize()
        }
    }
    private var color: Color {
        switch state {
        case .connected: return .green
        case .connecting, .searching: return .orange
        case .disconnected: return .secondary
        }
    }
    private var label: String {
        switch state {
        case .connected: return L("Bağlı")
        case .connecting: return L("Bağlanıyor…")
        case .searching: return L("Aranıyor…")
        case .disconnected: return L("Bağlı değil")
        }
    }
}

struct Tag: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .padding(.horizontal, 6).padding(.vertical, 2)
            .background(.quaternary, in: Capsule())
    }
}

struct BatteryBadge: View {
    let level: Int
    let charging: Bool
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbol)
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(level <= 20 ? .red : .primary)
                .font(.title3)
            Text(verbatim: percentText(level)).font(.title3.monospacedDigit().weight(.medium))
        }
    }
    private var symbol: String {
        if charging { return "battery.100percent.bolt" }
        switch level {
        case ..<13: return "battery.0percent"
        case ..<38: return "battery.25percent"
        case ..<63: return "battery.50percent"
        case ..<88: return "battery.75percent"
        default: return "battery.100percent"
        }
    }
}

// MARK: - Sections

/// The WH-1000XM5 badge reflects hardware verification from an earlier release.
/// Every other device is experimental (docs/multibrand/support-list.md).
struct ControlLevelBadge: View {
    let level: ControlLevel
    /// `hp.isHardwareTested`: Sony adapter and a model checked on real hardware (WH-1000XM5 only).
    let tested: Bool

    private var verified: Bool { tested && level == .full }

    var body: some View {
        Label(title, systemImage: verified ? "checkmark.seal.fill" : "flask")
            .font(.caption2.weight(.semibold))
            .labelStyle(.titleAndIcon)
            .lineLimit(1)
            .padding(.horizontal, 7).padding(.vertical, 2)
            .foregroundStyle(verified ? Color.accentColor : .secondary)
            .background((verified ? Color.accentColor : Color.secondary).opacity(0.14), in: Capsule())
            .help(help)
    }

    private var title: String {
        if verified { return L("Doğrulandı") }
        return level == .full ? L("Deneysel") : L("Deneysel — temel özellikler")
    }

    private var help: String {
        if verified {
            return L("WH-1000XM5 gerçek cihazda test edildi (son deneme: 1.8 sürümü, Aralık 2026).")
        }
        if level == .full {
            return L("Deneysel: bu model gerçek cihazda doğrulanmadı. Kulaklık yanıt verirse ayarları gösterilir; doğru çalıştıkları doğrulanmadı.")
        }
        return L("Deneysel: bu kulaklık gerçek cihazda doğrulanmadı. Temel bilgiler (pil, bağlantı) macOS üzerinden gösterilmeye çalışılır.")
    }
}

/// Everything a headphone without a vendor protocol gets: only what macOS itself exposes.
struct BasicControlsSection: View {
    @EnvironmentObject var hp: HeadphoneController
    @EnvironmentObject var store: ProfileStore
    var body: some View {
        Section {
            if let match = hp.brandMatch { BrandSwitchingNote(match: match) }
            LabeledContent(hp.isDemo ? L("Demo ses düzeyi") : L("Mac ses düzeyi")) {
                HStack {
                    Image(systemName: "speaker.fill").foregroundStyle(.secondary).accessibilityHidden(true)
                    Slider(value: Binding(get: { hp.systemVolume }, set: { hp.setSystemVolume($0) }), in: 0...100)
                        .disabled(hp.outputVolumeFixed && !hp.isDemo)
                    Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary).accessibilityHidden(true)
                }
            }
            HStack {
                Spacer()
                Button("Bağlantıyı kes") { hp.disconnect() }
            }
        } header: {
            Text("Temel kontroller")
        } footer: {
            // A brand adapter can change some of them.
            Text(hp.adapterKind.isBrandAdapter
                 ? L("Bu modelde Mac'ten neyin değiştirilebildiği ve geri kalanının nereden yapıldığı Kulaklık sekmesinde. Pil yüzdesi yalnızca kulaklık ya da macOS bildiriyorsa görünür.")
                 : L("Bu modelin kendi ayarları (gürültü modu, ekolayzer, tuşlar) Mac'ten değiştirilemiyor; neyin nereden yapıldığı Kulaklık sekmesinde. Pil yüzdesi yalnızca macOS bildiriyorsa görünür."))
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct AmbientSection: View {
    @EnvironmentObject var hp: HeadphoneController
    var body: some View {
        Section("Ortam Sesi Kontrolü") {
            NoiseModePicker()
            if hp.noiseMode == .ambient {
                LabeledContent("Ortam sesi seviyesi") {
                    HStack {
                        Slider(value: Binding(get: { hp.ambientLevel },
                                              set: { hp.ambientLevel = $0.rounded(); hp.sendAmbient() }),
                               in: 1...20, step: 1,
                               onEditingChanged: { hp.ambientSliderEditing($0) })
                            .onDisappear { hp.ambientSliderGone() }
                        Text(verbatim: "\(Int(hp.ambientLevel))").monospacedDigit().frame(width: 24, alignment: .trailing)
                    }
                }
                Toggle("Sese odaklan", isOn: Binding(get: { hp.focusOnVoice },
                                                     set: { hp.focusOnVoice = $0; hp.sendAmbient() }))
            }
            if let auto = hp.autoAmbient {
                Toggle(isOn: Binding(get: { auto }, set: { hp.setAutoAmbient($0) })) {
                    VStack(alignment: .leading) {
                        Text("Uyarlanabilir ortam sesi")
                        Text("Ortam sesi seviyesi çevredeki gürültüye göre kendiliğinden ayarlanır.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}

struct NoiseModePicker: View {
    @EnvironmentObject var hp: HeadphoneController
    var body: some View {
        HStack(spacing: 8) {
            ForEach(ListeningMode.allCases) { mode in
                let selected = hp.noiseMode == mode
                Button {
                    hp.setNoiseMode(mode)
                } label: {
                    VStack(spacing: 6) {
                        Image(systemName: mode.symbol).font(.title2)
                        // One line, a little smaller if needed, else two lines.
                        ViewThatFits(in: .horizontal) {
                            Text(mode.title).font(.caption.weight(.medium)).lineLimit(1)
                            Text(mode.title).font(.system(size: 9, weight: .medium)).lineLimit(1)
                            Text(mode.title).font(.system(size: 8, weight: .medium)).lineLimit(1)
                            Text(mode.title).font(.caption.weight(.medium)).lineLimit(2).minimumScaleFactor(0.8)
                                .multilineTextAlignment(.center)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.vertical, 10)
                    .background(selected ? AnyShapeStyle(.tint) : AnyShapeStyle(.quaternary.opacity(0.6)),
                                in: RoundedRectangle(cornerRadius: 10))
                    .foregroundStyle(selected ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                    .contentShape(RoundedRectangle(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text(verbatim: mode.title))
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

struct EqualizerSection: View {
    @EnvironmentObject var hp: HeadphoneController
    var body: some View {
        Section("Ekolayzer") {
            RowPicker("Ön ayar", selection: Binding(get: { hp.eqPreset ?? .off },
                                                    set: { hp.setEqPreset($0) })) {
                ForEach(hp.eqPresets) { Text($0.title).tag($0) }
            }
            if let preset = hp.eqPreset {
                EqBandsView(editable: preset.isEditable)
                if preset.isEditable {
                    HStack {
                        Spacer()
                        Button("Sıfırla") { hp.resetCustomEq() }
                    }
                } else {
                    Text("Bantları düzenlemek için Manuel veya Özel ön ayarını seçin.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct EqBandsView: View {
    @EnvironmentObject var hp: HeadphoneController
    let editable: Bool
    var bandHeight: CGFloat = 130

    var body: some View {
        let compact = bandHeight < 100
        let many = hp.eqBands.count > 6
        let labelW: CGFloat = many ? (compact ? 26 : 34) : (compact ? 40 : 52)
        let names = hp.eqBandNames
        HStack(alignment: .bottom, spacing: compact || many ? 1 : 6) {
            if hp.eqHasClearBass {
                VerticalBand(label: compact ? L("Bas") : "Clear Bass",
                             value: Binding(get: { hp.clearBass }, set: { hp.clearBass = $0 }),
                             editable: editable, onCommit: hp.sendCustomEq, height: bandHeight,
                             labelWidth: labelW, range: hp.eqRange)
                Divider().frame(height: bandHeight + 20)
            }
            ForEach(hp.eqBands.indices, id: \.self) { i in
                VerticalBand(label: i < names.count ? names[i] : "",
                             value: Binding(get: { i < hp.eqBands.count ? hp.eqBands[i] : 0 },
                                            set: { if i < hp.eqBands.count { hp.eqBands[i] = $0 } }),
                             editable: editable, onCommit: hp.sendCustomEq, height: bandHeight,
                             labelWidth: labelW, range: hp.eqRange)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
    }
}

/// A -range…+range vertical slider drawn by hand (macOS has no native vertical Slider).
struct VerticalBand: View {
    let label: String
    @Binding var value: Double
    let editable: Bool
    let onCommit: () -> Void
    var height: CGFloat = 130
    var labelWidth: CGFloat = 52
    var range: Double = 10

    var body: some View {
        VStack(spacing: 6) {
            Text(verbatim: Self.valueText(value))
                .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
            GeometryReader { geo in
                let h = geo.size.height
                let y = CGFloat((range - value) / (2 * range)) * h
                ZStack(alignment: .top) {
                    Capsule().fill(.quaternary).frame(width: 4)
                    Rectangle().fill(.secondary.opacity(0.4)).frame(width: 12, height: 1).offset(y: h / 2)
                    Capsule().fill(editable ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                        .frame(width: 4, height: abs(y - h / 2))
                        .offset(y: min(y, h / 2))
                    Circle().fill(.background).overlay(Circle().stroke(editable ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary), lineWidth: 2))
                        .frame(width: 14, height: 14)
                        .shadow(radius: 1)
                        .offset(y: y - 7)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .contentShape(Rectangle())
                .gesture(editable ? DragGesture(minimumDistance: 0)
                    .onChanged { g in
                        value = Self.snapped(range - Double(g.location.y / h) * 2 * range, range: range)
                    }
                    .onEnded { _ in onCommit() } : nil)
            }
            .frame(width: min(36, labelWidth), height: height)
            Text(label).font(.caption2).lineLimit(1).minimumScaleFactor(0.7).frame(width: labelWidth)
        }
        .opacity(editable ? 1 : 0.6)
        // VoiceOver gets a real slider; the bands of a read-only preset are only read out.
        .accessibilityRepresentation {
            if editable {
                Slider(value: Binding(get: { value }, set: { step(to: $0) }), in: -range...range, step: 1) { Text(verbatim: label) }
                    .accessibilityValue(Text(verbatim: Self.valueText(value)))
            } else {
                Text(verbatim: label + ", " + Self.valueText(value))
            }
        }
    }

    private func step(to new: Double) {
        let next = Self.snapped(new, range: range)
        guard next != value else { return }
        value = next
        onCommit()
    }

    static func valueText(_ value: Double) -> String { value > 0 ? "+\(Int(value))" : "\(Int(value))" }

    /// Whole steps inside the band's range.
    static func snapped(_ value: Double, range: Double) -> Double { min(range, max(-range, value.rounded())) }
}

struct SpeakToChatSection: View {
    @EnvironmentObject var hp: HeadphoneController
    var body: some View {
        if let stc = hp.speakToChat {
            Section {
                Toggle("Konuşarak Sohbet (Speak-to-Chat)", isOn: Binding(get: { stc }, set: { hp.setSpeakToChat($0) }))
                if stc {
                    RowPicker("Algılama hassasiyeti", selection: Binding(get: { hp.stcSensitivity ?? .auto },
                                                                        set: { hp.stcSensitivity = $0; hp.sendStcConfig() })) {
                        ForEach(ConversationSensitivity.allCases) { Text($0.title).tag($0) }
                    }
                    RowPicker("Normal moda dönüş", selection: Binding(get: { hp.stcTimeout ?? .standard },
                                                                     set: { hp.stcTimeout = $0; hp.sendStcConfig() })) {
                        ForEach(ConversationResumeDelay.allCases) { Text($0.title).tag($0) }
                    }
                }
            } header: {
                Text("Konuşarak Sohbet")
            } footer: {
                Text("Konuşmaya başladığınızda müzik durur ve ortam sesi açılır.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

struct SoundQualitySection: View {
    @EnvironmentObject var hp: HeadphoneController
    var body: some View {
        if hp.dseeControl != nil || hp.preferSoundQuality != nil {
            Section("Ses Kalitesi") {
                if let dsee = hp.dseeControl {
                    Toggle(isOn: Binding(get: { dsee }, set: { hp.setDsee($0) })) {
                        VStack(alignment: .leading) {
                            HStack(spacing: 6) {
                                Text("DSEE Extreme")
                                ExperimentalBadge(testFlightOnly: true)
                            }
                            Text("Sıkıştırılmış müziği yapay zekâ ile iyileştirir.").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
                if let q = hp.preferSoundQuality {
                    RowPicker("Bluetooth bağlantı önceliği", selection: Binding(get: { q }, set: { hp.setPreferSoundQuality($0) })) {
                        Text("Ses kalitesi").tag(true)
                        Text("Bağlantı kararlılığı").tag(false)
                    }
                }
            }
        }
    }
}

struct ControlsSection: View {
    @EnvironmentObject var hp: HeadphoneController
    var body: some View {
        Section("Kontroller") {
            if let touch = hp.touchPanelSwitch {
                Toggle("Dokunmatik panel", isOn: Binding(get: { touch }, set: { hp.setTouchPanel($0) }))
            }
            if let cb = hp.customButton {
                RowPicker("CUSTOM tuşu", selection: Binding(get: { cb }, set: { hp.setCustomButton($0) })) {
                    ForEach(LegacyButtonAssignment.allCases) { Text($0.title).tag($0) }
                }
            }
            if let mode = hp.ncButtonMode {
                RowPicker("NC/AMB tuşu döngüsü", selection: Binding(get: { mode }, set: { hp.setNcButtonMode($0) })) {
                    ForEach(ListeningButtonCycle.allCases) { Text($0.title).tag($0) }
                }
            }
            if hp.quickAccessDouble != nil {
                RowPicker("Hızlı erişim: 2 kez dokun", selection: Binding(get: { hp.quickAccessDouble ?? .off },
                                                                          set: { hp.quickAccessDouble = $0; hp.sendQuickAccess() })) {
                    ForEach(TapShortcut.allCases) { Text($0.title).tag($0) }
                }
                RowPicker("Hızlı erişim: 3 kez dokun", selection: Binding(get: { hp.quickAccessTriple ?? .off },
                                                                          set: { hp.quickAccessTriple = $0; hp.sendQuickAccess() })) {
                    ForEach(TapShortcut.allCases) { Text($0.title).tag($0) }
                }
            }
            if let va = hp.voiceAssistant {
                RowPicker("Sesli asistan", selection: Binding(get: { va }, set: { hp.setVoiceAssistant($0) })) {
                    ForEach(AssistantChoice.allCases) { Text($0.title).tag($0) }
                }
            }
            LabeledContent(hp.isDemo ? L("Demo ses düzeyi") : L("Mac ses düzeyi")) {
                HStack {
                    Image(systemName: "speaker.fill").foregroundStyle(.secondary).accessibilityHidden(true)
                    Slider(value: Binding(get: { hp.systemVolume }, set: { hp.setSystemVolume($0) }), in: 0...100)
                        .disabled(hp.outputVolumeFixed && !hp.isDemo)
                    Image(systemName: "speaker.wave.3.fill").foregroundStyle(.secondary).accessibilityHidden(true)
                }
            }
        }
    }
}

struct SystemSection: View {
    @EnvironmentObject var hp: HeadphoneController
    @State private var confirmPowerOff = false

    var body: some View {
        Section("Sistem") {
            if let p = hp.pauseWhenTakenOff {
                Toggle("Çıkarınca müziği duraklat", isOn: Binding(get: { p }, set: { hp.setPauseWhenTakenOff($0) }))
            }
            if let apo = hp.autoPowerOff {
                RowPicker("Otomatik kapanma", selection: Binding(get: { apo }, set: { hp.setAutoPowerOff($0) })) {
                    ForEach(RemovalShutdown.allCases) { Text($0.title).tag($0) }
                }
            }
            if let vg = hp.voiceGuidance {
                Toggle("Sesli bildirimler", isOn: Binding(get: { vg }, set: { hp.setVoiceGuidance($0) }))
            }
            if let sidetone = hp.sidetone {
                Toggle("Aramada kendi sesini duy", isOn: Binding(get: { sidetone }, set: { hp.setSidetone($0) }))
            }
            if let mp = hp.multipoint {
                Toggle(isOn: Binding(get: { mp }, set: { hp.setMultipoint($0) })) {
                    VStack(alignment: .leading) {
                        Text("Aynı anda 2 cihaza bağlan")
                        Text("Değişiklik kulaklığın yeniden bağlanmasına neden olabilir.").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            HStack {
                if hp.controlLevel == .full { Button("Ayarları yenile") { hp.requestAll() } }
                Spacer()
                Button("Bağlantıyı kes") { hp.disconnect() }
                if hp.has(.powerOff) {
                    Button("Kulaklığı kapat", role: .destructive) { confirmPowerOff = true }
                        .disabled(hp.isDemo)
                }
            }
        }
        .confirmationDialog("Kulaklık kapatılsın mı?", isPresented: $confirmPowerOff) {
            Button("Kapat", role: .destructive) { hp.powerOff() }
        }
    }
}

struct DevicesSection: View {
    @EnvironmentObject var hp: HeadphoneController
    @EnvironmentObject var store: ProfileStore
    @State private var confirmUnpair: PairedDevice?

    var body: some View {
        Section {
            if hp.pairedDevices.isEmpty {
                Text("Cihaz listesi alınamadı.").foregroundStyle(.secondary)
            }
            ForEach(hp.pairedDevices) { d in
                HStack(spacing: 10) {
                    Image(systemName: d.playing ? "speaker.wave.2.fill" : (d.connected ? "link" : "circle.dashed"))
                        .foregroundStyle(d.playing ? Color.accentColor : (d.connected ? .primary : .secondary))
                        .frame(width: 20)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(d.name)
                        Text(d.playing ? L("Ses bu cihazdan çalıyor") : (d.connected ? L("Bağlı") : L("Bağlı değil")))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    if d.connected && !d.playing && hp.pairedDevices.filter(\.connected).count > 1 {
                        Button("Sesi buraya al") { hp.switchPlayback(to: d) }
                    }
                    Menu {
                        if d.connected {
                            Button("Bağlantıyı kes") { hp.disconnectDevice(d) }
                        } else {
                            Button("Bağlan") { hp.connectDevice(d) }
                        }
                        Divider()
                        Button("Eşleştirmeyi kaldır…", role: .destructive) { confirmUnpair = d }
                    } label: {
                        Image(systemName: "ellipsis.circle").accessibilityLabel(Text(verbatim: d.name))
                    }
                    .menuStyle(.borderlessButton)
                    .menuIndicator(.hidden)
                    .fixedSize()
                }
            }
            if let auto = hp.autoSourceSwitch {
                Toggle(isOn: Binding(get: { auto }, set: { hp.setAutoSourceSwitch($0) })) {
                    VStack(alignment: .leading) {
                        Text("Otomatik ses kaynağı geçişi")
                        Text(auto ? L("Müzik başlatan cihaza kendiliğinden geçer.")
                                  : L("Ses, şu an çalan cihaza sabitlendi."))
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            if hp.thisMacInDeviceList != nil {
                Toggle(isOn: hp.autoPullBinding) {
                    VStack(alignment: .leading) {
                        Text("Mac'te ses başlayınca sesi Mac'e al")
                        Text("Telefondan müzik çalarken Mac'te bir video ya da ses başlarsa kulaklık kendiliğinden Mac'e geçer.")
                            .font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            HStack {
                if let pm = hp.pairingMode {
                    Toggle("Eşleştirme modu", isOn: Binding(get: { pm }, set: { hp.setPairingMode($0) }))
                }
                Spacer()
                Button("Yenile") { hp.refreshPairedDevices() }
            }
        } header: {
            Text("Eşleştirilmiş cihazlar")
        } footer: {
            if hp.pairingMode == true {
                Text("Kulaklık yeni cihazlara görünür. Telefonunuzun Bluetooth ayarlarından eşleştirin.")
            }
        }
        .confirmationDialog(String(format: L("%@ eşleştirmesi kaldırılsın mı?"), confirmUnpair?.name ?? ""),
                            isPresented: Binding(get: { confirmUnpair != nil }, set: { if !$0 { confirmUnpair = nil } }),
                            presenting: confirmUnpair) { d in
            Button("Eşleştirmeyi kaldır", role: .destructive) { hp.unpairDevice(d) }
        } message: { _ in
            Text("Bu cihaz kulaklığa tekrar bağlanmak için yeniden eşleştirilmelidir.")
        }
    }
}

struct AppSection: View {
    @EnvironmentObject var hp: HeadphoneController
    @AppStorage(AppPresence.dockIconKey) private var showsDockIcon = false
    @AppStorage(AppPresence.menuBarBatteryKey) private var showsMenuBarBattery = true
    var body: some View {
        Section {
            Picker("Görünüm", selection: Binding(get: { hp.appearance }, set: { hp.setAppearance($0) })) {
                ForEach(AppAppearance.allCases) { a in
                    Label(a.title, systemImage: a.symbol).tag(a)
                }
            }
            .pickerStyle(.segmented)
            Toggle("Mac açılınca başlat", isOn: Binding(get: { hp.launchAtLogin }, set: { hp.setLaunchAtLogin($0) }))
                .onAppear { hp.readLoginItem() }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in hp.readLoginItem() }
            if let msg = hp.loginItemMessage {
                Text(msg).font(.caption).foregroundStyle(.secondary)
            }
            Toggle(isOn: $showsDockIcon) {
                VStack(alignment: .leading) {
                    Text("Dock'ta göster")
                    Text("Kapalıyken uygulama yalnız menü çubuğunda durur. Simge görünmüyorsa uygulamayı yeniden açın; bu pencere gelir.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .onChange(of: showsDockIcon) { _, _ in AppPresence.dockSettingChanged() }
            Toggle(isOn: $showsMenuBarBattery) {
                VStack(alignment: .leading) {
                    Text("Menü çubuğunda pil yüzdesi")
                    Text("Çentikli Mac'lerde yer kalmayınca macOS menü çubuğu simgelerini gizleyebilir; kapatınca simge daha az yer kaplar.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            Toggle("Klavye kısayolları", isOn: $hp.hotkeyEnabled)
            if hp.hotkeyEnabled {
                ForEach(hp.availableHotKeys) { action in
                    LabeledContent {
                        HotKeyRecorder(action: action)
                    } label: {
                        HStack(spacing: 6) {
                            Text(action.title)
                            if action == .toggleDsee { ExperimentalBadge(testFlightOnly: true) }
                        }
                    }
                    if let err = hp.hotkeyErrors[action] {
                        Text(err).font(.caption).foregroundStyle(.red)
                    }
                    if action == .cycleMode {
                        RowPicker("Kısayol döngüsü", selection: $hp.hotkeyCycle) {
                            ForEach(HotKeyCycle.allCases) { Text($0.title).tag($0) }
                        }
                    }
                }
            }
            Toggle("Düşük pil bildirimi (%20, %10, %5)",
                   isOn: Binding(get: { hp.batteryAlerts }, set: { hp.setBatteryAlerts($0) }))
            Toggle("Mac'ler arası otomatik geçiş (deneysel)",
                   isOn: Binding(get: { hp.macHandoffEnabled }, set: { hp.setMacHandoff($0) }))
            Text("Sony dışı kulaklıklar için. Bu Mac'i kullanırken kulaklık bu Mac'e bağlı değilse sessizce bağlanmayı dener. Kullanırken başka bir cihaz kulaklığı alırsa geri almaz; elle bağlanınca, Mac uyanınca ya da 10 dk ara verip dönünce yeniden dener. Mac 10 dk boşta kalır ve ses çalmıyorsa kulaklığı bırakır. Her iki Mac'te de açın. Elle bağlantıyı kesince durur. AirPods ve Beats için macOS'un kendi geçişi önerilir. Donanımda test edilmedi.")
                .font(.caption).foregroundStyle(.secondary)
        } header: {
            Text("Uygulama")
        }
    }
}

/// The shortcut being recorded, one at most. Shortcuts are off while recording and every key press goes
/// to the recorder, so a second recorder, leaving the window or the app ends a recording left open.
@MainActor
final class HotKeyRecording: ObservableObject {
    static let shared = HotKeyRecording()

    @Published private(set) var owner: UUID?
    private var monitor: Any?
    private var observer: NSObjectProtocol?
    private var suspend: ((Bool) -> Void)?
    private var capture: ((HotKeyCombo) -> Bool)?

    /// `suspend` turns the shortcuts off and on again; `capture` stores a combination, false when it is taken.
    func start(_ id: UUID, suspend: @escaping (Bool) -> Void, capture: @escaping (HotKeyCombo) -> Bool) {
        stop()
        owner = id
        self.suspend = suspend
        self.capture = capture
        suspend(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, self.owner != nil else { return event }
            self.pressed(keyCode: event.keyCode, combo: HotKeyCombo(event: event))
            return nil
        }
        observer = NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.stop() }
        }
    }

    func pressed(keyCode: UInt16, combo: HotKeyCombo?) {
        if keyCode == 53 { stop(); return }                        // Esc
        guard let combo else { NSSound.beep(); return }            // needs ⌘, ⌃ or ⌥
        if capture?(combo) == true { stop() } else { suspend?(true); NSSound.beep() }
    }

    /// Ends the recording; with an id only when it is that recorder's.
    func stop(_ id: UUID? = nil) {
        guard let owner, id == nil || id == owner else { return }
        if let monitor { NSEvent.removeMonitor(monitor) }
        if let observer { NotificationCenter.default.removeObserver(observer) }
        monitor = nil
        observer = nil
        self.owner = nil
        let resume = suspend
        suspend = nil
        capture = nil
        resume?(false)
    }
}

/// Click, then press a new key combination (Esc cancels).
struct HotKeyRecorder: View {
    @EnvironmentObject var hp: HeadphoneController
    let action: HotKeyAction
    @ObservedObject private var recorder = HotKeyRecording.shared
    @State private var id = UUID()

    private var recording: Bool { recorder.owner == id }

    init(action: HotKeyAction) { self.action = action }

    var body: some View {
        HStack(spacing: 8) {
            Button {
                if recording { recorder.stop(id) } else {
                    recorder.start(id, suspend: { hp.suspendHotKey($0) }, capture: { hp.setHotkey($0, for: action) == nil })
                }
            } label: {
                Text(recording ? L("Tuşlara basın…") : (hp.hotkeys[action]?.display ?? L("Kaydet…")))
                    .frame(minWidth: 96)
            }
            .buttonStyle(.bordered)
            .tint(recording ? .accentColor : nil)
            if hp.hotkeys[action] != nil && !recording {
                Button { hp.setHotkey(nil, for: action) } label: {
                    Image(systemName: "xmark.circle.fill").accessibilityLabel(L("Kısayolu kaldır"))
                }
                    .buttonStyle(.borderless).foregroundStyle(.secondary)
                    .help(L("Kısayolu kaldır"))
            }
        }
        .onDisappear { recorder.stop(id) }
    }
}

struct LogView: View {
    @EnvironmentObject var hp: HeadphoneController
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 1) {
                    ForEach(Array(hp.logLines.enumerated()), id: \.offset) { i, line in
                        Text(line).font(.system(size: 10, design: .monospaced)).textSelection(.enabled).id(i)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(height: 160)
            // The last line, not the count: the log stays at 400 lines once it is full.
            .onChange(of: hp.logLines.last) { _, _ in proxy.scrollTo(hp.logLines.count - 1, anchor: .bottom) }
        }
    }
}

// MARK: - Menu bar

struct MenuBarView: View {
    @EnvironmentObject var hp: HeadphoneController
    @Environment(\.openWindow) private var openWindow
    @Environment(\.requestReview) private var requestReview

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HeaderView()
            if hp.state == .connected {
                if hp.has(.noiseControl) { NoiseModePicker() }
                if hp.controlLevel == .full { ProfileChips() }
                MenuHandoffButtons()
                if hp.isDemo, hp.adapterKind == .generic, let note = hp.demoNote {
                    Text(verbatim: note).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                if hp.noiseMode == .ambient {
                    HStack {
                        Image(systemName: "ear").foregroundStyle(.secondary).accessibilityHidden(true)
                        Slider(value: Binding(get: { hp.ambientLevel },
                                              set: { hp.ambientLevel = $0.rounded(); hp.sendAmbient() }),
                               in: 1...20, step: 1,
                               onEditingChanged: { hp.ambientSliderEditing($0) })
                            .onDisappear { hp.ambientSliderGone() }
                            .accessibilityLabel(L("Ortam sesi seviyesi"))
                        Text(verbatim: "\(Int(hp.ambientLevel))").monospacedDigit().frame(width: 22)
                    }
                    Toggle(isOn: Binding(get: { hp.focusOnVoice },
                                         set: { hp.focusOnVoice = $0; hp.sendAmbient() })) {
                        Text("Sese odaklan").frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .toggleStyle(.switch)
                }
                if let eq = hp.eqPreset {
                    Divider()
                    Picker("Ekolayzer", selection: Binding(get: { eq }, set: { hp.setEqPreset($0) })) {
                        ForEach(hp.eqPresets) { Text($0.title).tag($0) }
                    }
                    EqBandsView(editable: eq.isEditable, bandHeight: 84)
                    HStack {
                        Text("Bas ← → Tiz").font(.caption).foregroundStyle(.secondary)
                        Spacer()
                        if eq.isEditable {
                            Button("Sıfırla") { hp.resetCustomEq() }.controlSize(.small)
                        } else {
                            Button("Düzenle") { hp.setEqPreset(.editable(in: hp.eqPresets)) }.controlSize(.small)
                        }
                    }
                }
                if let stc = hp.speakToChat {
                    Toggle(isOn: Binding(get: { stc }, set: { hp.setSpeakToChat($0) })) {
                        Text("Konuşarak Sohbet").frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .toggleStyle(.switch)
                }
                if let dsee = hp.dseeControl {
                    Toggle(isOn: Binding(get: { dsee }, set: { hp.setDsee($0) })) {
                        HStack(spacing: 6) {
                            Text("DSEE Extreme")
                            ExperimentalBadge(testFlightOnly: true)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .toggleStyle(.switch)
                }
                if hp.has(.noiseControl) { MenuHotKeyRow() }
                if hp.showsExperimental { SelfTestRow() }
                let connected = hp.pairedDevices.filter(\.connected)
                if connected.count > 1 {
                    Divider()
                    Text("Ses kaynağı").font(.caption).foregroundStyle(.secondary)
                    ForEach(connected) { d in
                        Button {
                            if !d.playing { hp.switchPlayback(to: d) }
                        } label: {
                            HStack {
                                Image(systemName: d.playing ? "checkmark.circle.fill" : "circle").accessibilityHidden(true)
                                Text(d.name)
                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(d.playing ? .isSelected : [])
                    }
                }
            } else if hp.state == .connecting {
                HStack {
                    ProgressView().controlSize(.small).accessibilityHidden(true)
                    Button("Vazgeç") { hp.disconnect() }
                }
            } else {
                if case .disconnected(let reason?) = hp.state {
                    Text(verbatim: reason).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
                }
                Button("Bağlan") { hp.connectChosen() }
                if hp.canHandOffAudio {
                    Button { hp.playOnMac() } label: {
                        Label("Sesi Mac'e al", systemImage: "laptopcomputer")
                    }
                }
            }
            DiagnosticsMenuRow()
            Divider()
            HStack {
                Button("Tüm ayarlar…") {
                    openWindow(id: "main")
                    AppPresence.showMainWindow()
                }
                .fixedSize()
                Spacer()
                Button("App Store'da değerlendir") { NSWorkspace.shared.open(ReviewPrompt.writeReviewURL) }
                    .buttonStyle(.link)
                    .font(.caption)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer()
                Button("Çıkış") { NSApp.terminate(nil) }.fixedSize()
            }
        }
        .padding(16)
        .frame(width: 340)
        .onAppear {
            ReviewPrompt.shared.requestIfEligible(isDemo: hp.isDemo, connected: hp.state == .connected) { requestReview() }
        }
    }
}

/// TestFlight-only: checks the new shortcuts on the connected headphones and copies a report.
struct SelfTestRow: View {
    @EnvironmentObject var hp: HeadphoneController
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: "stethoscope").foregroundStyle(.secondary).accessibilityHidden(true)
                Button(hp.selfTestRunning ? L("Öz-test sürüyor…") : L("Donanım öz-testi")) { hp.runHardwareSelfTest() }
                    .buttonStyle(.plain)
                    .disabled(hp.selfTestRunning || hp.isDemo)
                Spacer()
                ExperimentalBadge(testFlightOnly: true)
            }
            if let message = hp.selfTestMessage {
                Text(message).font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// Noise-mode shortcut, changeable right from the menu.
struct MenuHotKeyRow: View {
    @EnvironmentObject var hp: HeadphoneController
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Image(systemName: "keyboard").foregroundStyle(.secondary).accessibilityHidden(true)
                Text("Mod kısayolu").fixedSize(horizontal: false, vertical: true)
                Spacer()
                HotKeyRecorder(action: .cycleMode).controlSize(.small)
            }
            if let err = hp.hotkeyErrors[.cycleMode] {
                Text(err).font(.caption).foregroundStyle(.red).fixedSize(horizontal: false, vertical: true)
            }
            if !hp.hotkeyEnabled {
                Text("Klavye kısayolları kapalı; yeni bir kısayol kaydedince açılır.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}
