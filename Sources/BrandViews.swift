// The brand screens: brand colour and name in the header, the support badge, the "Headphones" tab
// (identity, model matrix, what the brand adapter read, per device settings), the brand welcome
// and Settings > Brands. No logos or product photos: SF Symbols and the brand's colour only.
import AppKit
import SwiftUI

extension HeadphoneController {
    /// Badge for the connected headphones. A brand demo runs on the generic layer whatever the brand:
    /// it shows the model's badge from the catalog, as the real headphones would get it.
    var supportBadge: SupportBadge {
        if isDemo, adapterKind == .generic, let match = brandMatch, let model = match.model {
            return SupportBadge.of(brand: match.brand, model: model)
        }
        return SupportBadge.current(adapterKind: adapterKind, isHardwareTested: isHardwareTested, behavior: brandMatch?.behavior)
    }

    /// The model's own listening mode right now, if a brand adapter reported one.
    var brandCurrentMode: BrandMode? {
        if let fp = activeAdapter as? FastPairAdapter, let m = fp.anc?.current {
            switch m {
            case .anc: return .anc
            case .transparent: return .ambient
            case .adaptive: return .adaptive
            case .off: return .off
            }
        }
        if let s = activeAdapter as? SennheiserAdapter {
            if s.noiseModes?.adaptive == true { return .adaptive }
            if s.noiseModes?.transparency == true { return .ambient }
            if let on = s.ancOn { return on ? .anc : .off }
        }
        if let b = activeAdapter as? BoseAdapter, let i = b.modeIndex { return i == 0 ? .anc : i == 1 ? .ambient : .extra(BoseAdapter.modeTitle(i)) }
        if let c = activeAdapter as? BrandControls, let mode = c.noiseSelection.flatMap(c.brandMode) {
            // "Adaptive" is a level of noise cancelling where the model has no mode of that name.
            return mode == .adaptive && brandMatch?.model?.listeningModes.contains(.adaptive) == false ? .anc : mode
        }
        return nil
    }

    /// Per device auto pull; without headphones it is the global switch. The demo changes nothing real.
    var autoPullBinding: Binding<Bool> {
        Binding(get: { self.demoAutoPull ?? self.effectiveAutoPull }, set: { on in
            if self.isDemo { self.demoAutoPull = on }
            else if self.currentAddress.isEmpty { ProfileStore.shared.autoPullAudio = on } else { self.updateDeviceSettings { $0.autoPull = on } }
        })
    }
}

extension BrandMatch {
    /// Sony keeps the app's own colour: the app was designed around the WH-1000XM5.
    func accent(_ scheme: ColorScheme) -> Color? {
        brand.id == "sony" ? nil : BrandAccent.color(hex: brand.accentHex, dark: scheme == .dark)
    }
}

/// Puts the brand's colour on everything that uses the tint (tabs, toggles, sliders, badges).
struct BrandTint: ViewModifier {
    let match: BrandMatch?
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        content.tint(match?.accent(scheme))
    }
}

extension View {
    func brandTint(_ match: BrandMatch?) -> some View { modifier(BrandTint(match: match)) }
}

// MARK: - Header pieces

struct SupportBadgeView: View {
    let badge: SupportBadge
    var lines = 1
    var body: some View {
        Label(badge.title, systemImage: badge.symbol)
            .font(.caption2.weight(.semibold))
            .labelStyle(.titleAndIcon)
            .lineLimit(lines)
            .padding(.horizontal, 7).padding(.vertical, 2)
            .foregroundStyle(badge == .tested ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            .background(badge == .tested ? AnyShapeStyle(.tint.opacity(0.14)) : AnyShapeStyle(Color.secondary.opacity(0.14)), in: RoundedRectangle(cornerRadius: 9))
            .help(badge.help)
    }
}

/// Marks what is not yet verified on real headphones: the experimental brand adapters (in every build)
/// and a few features that only TestFlight builds show.
struct ExperimentalBadge: View {
    var testFlightOnly = false

    static func helpText(testFlightOnly: Bool) -> String {
        testFlightOnly ? L("Yalnız TestFlight sürümünde; geliştiricinin kulaklığında henüz doğrulanmadı.") : SupportBadge.experimental.help
    }

    var body: some View {
        Text("Deneysel")
            .font(.caption2.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 7).padding(.vertical, 2)
            .foregroundStyle(.secondary)
            .background(Color.secondary.opacity(0.14), in: Capsule())
            .help(Self.helpText(testFlightOnly: testFlightOnly))
    }
}

/// "SENNHEISER" above the name, in the brand's colour.
struct BrandEyebrow: View {
    let match: BrandMatch?
    var body: some View {
        if let match {
            Text(verbatim: match.brand.displayName.uppercased())
                .font(.system(size: 10.5, weight: .heavy))
                .tracking(1.4)
                .foregroundStyle(.tint)
                .lineLimit(1)
        }
    }
}

/// One ring for headphones, left / right / case for earbuds.
struct HeadphoneBatteries: View {
    @EnvironmentObject var hp: HeadphoneController
    var compact = false

    /// True wireless headphones that report each earbud.
    static func hasBuds(_ hp: HeadphoneController) -> Bool { hp.batteryLeft != nil || hp.batteryRight != nil }

    var body: some View {
        if Self.hasBuds(hp) {
            if compact {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 10) { budChips; caseChip }
                    VStack(alignment: .leading, spacing: 3) {
                        HStack(spacing: 10) { budChips }
                        caseChip
                    }
                }
            } else {
                HStack(spacing: 8) {
                    bud(hp.batteryLeft, L("Sol"))
                    bud(hp.batteryRight, L("Sağ"))
                    if let c = hp.batteryCase { bud(c, L("Kutu")) }
                }
            }
        } else if let b = hp.battery {
            BatteryRing(level: b, charging: hp.charging, size: compact ? 44 : 52)
        }
    }

    @ViewBuilder private var budChips: some View {
        chip(hp.batteryLeft, L("Sol"))
        chip(hp.batteryRight, L("Sağ"))
    }

    @ViewBuilder private var caseChip: some View {
        if let c = hp.batteryCase { chip(c, L("Kutu")) }
    }

    @ViewBuilder private func bud(_ level: Int?, _ title: String) -> some View {
        VStack(spacing: 2) {
            if let level {
                BatteryRing(level: level, charging: false, size: 40)
            } else {
                Circle().stroke(.primary.opacity(0.1), lineWidth: 4).frame(width: 40, height: 40)
                    .overlay(Text(verbatim: "–").font(.caption).foregroundStyle(.secondary))
            }
            Text(title).font(.system(size: 9.5, weight: .semibold)).foregroundStyle(.secondary).lineLimit(1).fixedSize()
        }
        .accessibilityRepresentation { Text(verbatim: title + ", " + (level.map(percentText) ?? "–")) }
    }

    /// Menu bar: "Sol %80" with a battery glyph, in one line.
    private func chip(_ level: Int?, _ title: String) -> some View {
        HStack(spacing: 4) {
            Image(systemName: Self.glyph(level)).foregroundStyle(level.map { $0 <= 20 ? Color.red : Color.green } ?? .secondary)
                .accessibilityHidden(true)
            Text(verbatim: title).foregroundStyle(.secondary)
            Text(verbatim: level.map(percentText) ?? "–").monospacedDigit()
        }
        .font(.caption.weight(.medium))
        .lineLimit(1)
        .fixedSize()
        .accessibilityRepresentation { Text(verbatim: title + ", " + (level.map(percentText) ?? "–")) }
    }

    static func glyph(_ level: Int?) -> String {
        guard let level else { return "battery.0percent" }
        switch level {
        case ..<13: return "battery.0percent"
        case ..<38: return "battery.25percent"
        case ..<63: return "battery.50percent"
        case ..<88: return "battery.75percent"
        default: return "battery.100percent"
        }
    }
}

/// Brand name with the support badge next to it (one line above the device name).
struct BrandEyebrowRow: View {
    @EnvironmentObject var hp: HeadphoneController
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                BrandEyebrow(match: hp.brandMatch).fixedSize()
                SupportBadgeView(badge: hp.supportBadge).fixedSize()
            }
            VStack(alignment: .leading, spacing: 3) {
                BrandEyebrow(match: hp.brandMatch)
                SupportBadgeView(badge: hp.supportBadge, lines: 2).fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Sound tab: the brand's listening modes

/// Models whose modes the Mac cannot switch: the brand's own names, which one is on (if a brand
/// adapter read it) and how to change it on the headphones.
struct BrandModesSection: View {
    @EnvironmentObject var hp: HeadphoneController
    let match: BrandMatch
    let model: ModelProfile

    var body: some View {
        Section {
            let current = hp.brandCurrentMode
            FlowChips(items: model.listeningModes.map { mode in
                (match.brand.term(for: mode), mode.symbol, current == mode)
            })
            if let steps = model.buttonSteps?.switchMode?.steps {
                StepsRow(badge: match.behavior.support == .planned ? .planned : .onDevice, steps: steps)
            } else {
                StepsRow(badge: match.behavior.support == .planned ? .planned : .onDevice,
                         steps: L("Modu kulaklığın tuşundan ya da markanın telefon uygulamasından değiştir."))
            }
        } header: {
            Text(String(format: L("%@ dinleme modları"), match.brand.displayName))
        } footer: {
            if current == nil, [.fastPair, .sennheiser, .bose].contains(hp.adapterKind) {
                Text("Kulaklık etkin modu bildirince burada işaretlenir (deneysel).").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private var current: BrandMode? { hp.brandCurrentMode }
}

/// Mode names as chips; the active one filled with the brand colour.
struct FlowChips: View {
    let items: [(title: String, symbol: String, on: Bool)]
    var body: some View {
        FlowLayout(spacing: 6) {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                Label(item.title, systemImage: item.symbol)
                    .font(.callout.weight(.medium))
                    .labelStyle(.titleAndIcon)
                    .lineLimit(1)
                    .padding(.horizontal, 10).padding(.vertical, 6)
                    .foregroundStyle(item.on ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
                    .background(item.on ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary.opacity(0.07)),
                                in: RoundedRectangle(cornerRadius: 9, style: .continuous))
                    .accessibilityAddTraits(item.on ? .isSelected : [])
            }
        }
    }
}

/// Lays chips out in rows, wrapping to the next row when the width runs out. A chip wider than a whole
/// row gets the row's width, so its text is shortened instead of running past the edge.
struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    private func size(_ subview: LayoutSubview, width: CGFloat) -> CGSize {
        let natural = subview.sizeThatFits(.unspecified)
        return natural.width <= width ? natural : subview.sizeThatFits(ProposedViewSize(width: width, height: nil))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = arrange(width: proposal.width ?? .infinity, subviews: subviews)
        let width = rows.map { $0.width }.max() ?? 0
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(0, rows.count - 1))
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in arrange(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for i in row.indices {
                let size = size(subviews[i], width: bounds.width)
                subviews[i].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row { var indices: [Int] = []; var width: CGFloat = 0; var height: CGFloat = 0 }

    private func arrange(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for i in subviews.indices {
            let size = size(subviews[i], width: width)
            if !rows[rows.count - 1].indices.isEmpty, rows[rows.count - 1].width + spacing + size.width > width {
                rows.append(Row())
            }
            var row = rows[rows.count - 1]
            row.width += (row.indices.isEmpty ? 0 : spacing) + size.width
            row.height = max(row.height, size.height)
            row.indices.append(i)
            rows[rows.count - 1] = row
        }
        return rows
    }
}

/// "Done on the headphones" with the brand's button steps.
struct StepsRow: View {
    let badge: FeatureRow.Badge
    let steps: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let t = badge.title { FeatureBadgeView(badge: badge, title: t) }
            Text(verbatim: steps).font(.callout).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
        }
    }
}

struct FeatureBadgeView: View {
    let badge: FeatureRow.Badge
    let title: String

    private var symbol: String {
        switch badge {
        case .fromMac: return "laptopcomputer"
        case .shown: return "eye"
        case .experimental: return "flask"
        case .macOS: return "apple.logo"
        case .onDevice: return "hand.tap"
        case .planned: return "calendar.badge.clock"
        case .info: return "info.circle"
        }
    }

    var body: some View {
        Label(title, systemImage: symbol)
            .font(.caption2.weight(.semibold))
            .labelStyle(.titleAndIcon)
            .lineLimit(1)
            .padding(.horizontal, 6).padding(.vertical, 2)
            .foregroundStyle(badge == .fromMac ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
            .background(badge == .fromMac ? AnyShapeStyle(.tint.opacity(0.14)) : AnyShapeStyle(Color.secondary.opacity(0.12)), in: Capsule())
    }
}

/// Switching devices on headphones without multipoint, or the Apple/Beats note.
struct BrandSwitchingNote: View {
    let match: BrandMatch

    /// Names the model when it is known: not every Beats model switches by itself (Apple's Beats guide).
    private var switchingText: String {
        if let model = match.model {
            return String(format: L("%@, aynı Apple hesabındaki cihazlar arasında kendisi geçiş yapar. Bu yüzden otomatik Mac'e geçiş varsayılan olarak kapalı."), model.name)
        }
        if match.brand.id == "beats" {
            return L("Bazı Beats modelleri aynı Apple hesabındaki cihazlar arasında kendisi geçiş yapar; model seçilince burada yazar. Otomatik Mac'e geçiş varsayılan olarak kapalı.")
        }
        return String(format: L("%@ kulaklıklar, aynı Apple hesabındaki cihazlar arasında kendisi geçiş yapar. Bu yüzden otomatik Mac'e geçiş varsayılan olarak kapalı."), match.brand.displayName)
    }
    var body: some View {
        if match.behavior.macOSManagesSwitching {
            Text(switchingText).font(.caption).foregroundStyle(.secondary)
        } else if match.model?.multipoint == true {
            Label("Çoklu bağlantı var: Mac'e çekince telefon bağlı kalır.", systemImage: "point.3.connected.trianglepath.dotted")
                .font(.caption).foregroundStyle(.secondary)
        } else if match.model?.multipoint == false {
            DisclosureGroup("Cihaz değiştirme rehberi") {
                Text(verbatim: L("Bu model aynı anda tek cihaza bağlanır. \"Sesi Mac'e al\" kulaklığı telefondan alır; telefona dönmek için telefonun Bluetooth menüsünden kulaklığı seç.")
                     + (match.brand.pairingMode.map { "\n\n" + L("Yeni cihaz eşleştirmek için:") + " " + $0.steps } ?? ""))
                    .font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Headphones tab

struct DeviceIdentitySection: View {
    @EnvironmentObject var hp: HeadphoneController

    var body: some View {
        Section {
            if let match = hp.brandMatch {
                LabeledContent("Marka", value: match.brand.displayName)
                // Always open: a renamed or misread model can be corrected, and "Automatic" undoes it.
                RowPicker("Model", selection: Binding(get: { match.isUserChoice ? match.model?.id ?? "" : "" },
                                                      set: { hp.chooseModel($0.isEmpty ? nil : $0) })) {
                    Text(match.isUserChoice || match.model == nil ? L("Otomatik")
                         : String(format: L("Otomatik (%@)"), match.model?.name ?? "")).tag("")
                    Divider()
                    ForEach(BrandSelection.choices(for: match)) { Text(verbatim: $0.name).tag($0.id) }
                }
                LabeledContent("Tanıma") {
                    Text(match.isUserChoice ? L("Elle seçildi (bu kulaklık için)") : match.reason.explanation).foregroundStyle(.secondary)
                }
                LabeledContent("Destek") { SupportBadgeView(badge: hp.supportBadge) }
                if let app = match.brand.companionApp, app.name.count < 40 {
                    LabeledContent("Markanın uygulaması", value: app.name)
                }
            } else {
                LabeledContent("Marka", value: L("Tanınmadı"))
                LabeledContent("Destek") { SupportBadgeView(badge: hp.supportBadge) }
                Text("Bu kulaklık marka listesinde yok. Bağlantı, sesi Mac'e alma ve (macOS bildiriyorsa) pil yine çalışır.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            if let fw = hp.firmware { LabeledContent("Kulaklık yazılımı", value: fw) }
        } header: {
            Text("Bu kulaklık")
        } footer: {
            VStack(alignment: .leading, spacing: 4) {
                DeviceReportButton()
                ReportModelLink()
            }
        }
    }
}

/// "Report my device": copies a report of the model, adapter and what it read (no name, address
/// or serial) and opens the report form, for every adapter and model.
struct DeviceReportButton: View {
    @EnvironmentObject var hp: HeadphoneController
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Button {
                HardwareSelfTest.copy(HardwareSelfTest.deviceReport(hp))
                copied = true
                if let url = ReportModelLink.url { NSWorkspace.shared.open(url) }
            } label: {
                Label(L("Cihazımı bildir"), systemImage: "doc.on.clipboard")
            }
            .disabled(hp.isDemo)
            if copied {
                Text(L("Rapor panoya kopyalandı; formdaki alana yapıştırın. Kulaklığın adını, adresini ya da seri numarasını içermez."))
                    .foregroundStyle(.secondary)
            }
        }
        .font(.caption)
    }
}

struct ReportModelLink: View {
    /// The form only: the headphones' Bluetooth name can hold a person's name ("Ayşe's AirPods"), so
    /// nothing about the device goes into the URL. The user writes what they want in the form.
    static let url = URL(string: "https://github.com/kulaklikkontrol/kulaklikkontrol.github.io/issues/new?template=model-report.yml")

    var body: some View {
        if let url = Self.url {
            Link(destination: url) {
                Label("Kulaklığın listede yok mu ya da yanlış mı tanındı? Bildir", systemImage: "envelope")
            }
            .font(.caption)
        }
    }
}

struct FeatureMatrixSection: View {
    @EnvironmentObject var hp: HeadphoneController
    let match: BrandMatch

    private func title(_ row: FeatureRow) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: row.symbol).foregroundStyle(.tint).frame(width: 20).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: row.title).font(.callout.weight(.semibold))
                Text(verbatim: row.value).font(.callout).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    var body: some View {
        Section {
            ForEach(BrandFeatureMatrix.rows(match: match, adapterKind: hp.adapterKind, batteryKnown: hp.battery != nil)) { row in
                VStack(alignment: .leading, spacing: 5) {
                    if let t = row.badge.title {
                        RoomyRow(spacing: 8, minLabelWidth: 220, alignment: .top) {
                            title(row)
                            FeatureBadgeView(badge: row.badge, title: t)
                        }
                    } else {
                        title(row)
                    }
                    if let note = row.note {
                        Text(verbatim: note).font(.caption).foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.leading, 30)
                    }
                    if let steps = row.steps {
                        DisclosureGroup("Nasıl yapılır") {
                            Text(verbatim: steps).font(.callout).foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .font(.caption)
                        .padding(.leading, 30)
                    }
                }
                .padding(.vertical, 2)
            }
        } header: {
            Text(match.model.map { String(format: L("%@ modelinde ne var, Mac'ten ne yönetilir"), $0.name) }
                 ?? String(format: L("%@ kulaklıklarda ne var"), match.brand.displayName))
        } footer: {
            Text("Bilgiler markanın resmi ürün sayfası ve kılavuzlarından. Yalnız WH-1000XM5 gerçek cihazda test edildi.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

/// What an experimental brand adapter read from the headphones.
struct VendorDataSection: View {
    @EnvironmentObject var hp: HeadphoneController

    var body: some View {
        if let fp = hp.activeAdapter as? FastPairAdapter {
            FastPairAdapterSection(adapter: fp)
        } else if let s = hp.activeAdapter as? SennheiserAdapter {
            SennheiserAdapterSection(adapter: s)
        } else if let b = hp.activeAdapter as? BoseAdapter {
            BoseAdapterSection(adapter: b, hostAddress: hp.hostAddress)
        } else if let t = hp.activeAdapter as? TechnicsAdapter {
            TechnicsAdapterSection(adapter: t)
        } else if let j = hp.activeAdapter as? JBLAdapter {
            BrandControlsSection(adapter: j)
        } else if let c = hp.activeAdapter as? CMFAdapter {
            BrandControlsSection(adapter: c)
        } else if let r = hp.activeAdapter as? RedmiAdapter {
            BrandControlsSection(adapter: r)
        } else if let t = hp.activeAdapter as? JBLTuneAdapter {
            BrandControlsSection(adapter: t)
        } else if let q = hp.activeAdapter as? QCYAdapter {
            BrandControlsSection(adapter: q)
        } else if let m = hp.activeAdapter as? RealmeAdapter {
            BrandControlsSection(adapter: m)
        } else if let b = hp.activeAdapter as? BoseQC35Adapter {
            BrandControlsSection(adapter: b)
        }
    }
}

/// Technics: read only.
private struct TechnicsAdapterSection: View {
    @ObservedObject var adapter: TechnicsAdapter

    var body: some View {
        if adapter.noiseControl != nil || adapter.multipoint != nil {
            Section {
                if let nc = adapter.noiseControl {
                    LabeledContent("Etkin mod") {
                        Text(nc.mode == .anc ? L("Gürültü engelleme") : L("Ortam sesi")).foregroundStyle(.secondary)
                    }
                }
                if let mp = adapter.multipoint {
                    LabeledContent("Çoklu bağlantı") { Text(mp ? L("açık") : L("kapalı")).foregroundStyle(.secondary) }
                }
            } header: {
                HStack { Text(verbatim: "Technics"); ExperimentalBadge() }
            } footer: {
                Text("Yalnız okunur; kulaklığa ayar yazılmaz. Donanımda test edilmedi.").font(.caption)
            }
        }
    }
}

struct DeviceSettingsSection: View {
    @EnvironmentObject var hp: HeadphoneController
    @State private var nickname = ""
    @State private var confirmForget = false
    @State private var macHasMicrophone = AudioDevices.builtInInput() != nil

    private enum AutoPull: String, CaseIterable, Identifiable {
        case brand, on, off
        var id: String { rawValue }
    }

    var body: some View {
        let s = hp.currentDeviceSettings
        let demo = hp.currentAddress.isEmpty
        Section {
            TextField("Takma ad", text: $nickname, prompt: Text(verbatim: hp.deviceName))
                .onSubmit(saveNickname)
                .onChange(of: nickname) { _, _ in saveNickname() }
            RowPicker("Mac'te ses başlayınca kulaklığa geç", selection: Binding(
                get: { s.autoPull.map { $0 ? AutoPull.on : .off } ?? .brand },
                set: { v in hp.updateDeviceSettings { $0.autoPull = v == .brand ? nil : v == .on } })) {
                Text(brandDefaultTitle).tag(AutoPull.brand)
                Text("Açık").tag(AutoPull.on)
                Text("Kapalı").tag(AutoPull.off)
            }
            Toggle("Ses düzeyini bu kulaklık için hatırla", isOn: Binding(
                get: { s.rememberVolume }, set: { v in hp.updateDeviceSettings { $0.rememberVolume = v } }))
            Toggle(isOn: Binding(get: { s.useMacMicrophone }, set: { v in hp.updateDeviceSettings { $0.useMacMicrophone = v } })) {
                VStack(alignment: .leading) {
                    Text("Mac mikrofonunu kullan")
                    Text(macHasMicrophone
                         ? L("Bu kulaklık macOS'un varsayılan girişi olunca girişi Mac'in kendi mikrofonuna alır; kulaklık yüksek kaliteli ses profilinde kalır. Mikrofonu kendi ayarından seçen uygulamaları (ör. aramada kulaklığı seçtiyseniz) değiştirmez.")
                         : L("Bu Mac'te dahili mikrofon yok; bu seçenek burada çalışmaz."))
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
            .disabled(!macHasMicrophone && !s.useMacMicrophone)
            if let typical = s.typicalConnectTime {
                LabeledContent("Bağlanma süresi") {
                    Text(String(format: L("genelde %.0f sn · bekleme %.0f sn"), typical, s.learnedConnectTimeout ?? 15))
                        .foregroundStyle(.secondary)
                }
            }
            HStack {
                Spacer()
                Button("Bu kulaklığın ayarlarını sıfırla") { confirmForget = true }
            }
        } header: {
            Text("Bu kulaklığa özel")
        } footer: {
            Text(demo ? L("Demo modunda kulaklığa özel ayarlar kaydedilmez.")
                      : L("Ayarlar bu kulaklığın Bluetooth adresine göre bu Mac'te saklanır."))
                .font(.caption).foregroundStyle(.secondary)
        }
        .disabled(demo)
        .onAppear { nickname = s.nickname ?? "" }
        // Both pairs connected: going from one to the other does not close this tab.
        .onChange(of: hp.currentAddress) { _, _ in nickname = hp.currentDeviceSettings.nickname ?? "" }
        .confirmationDialog("Bu kulaklık için kaydedilenler silinsin mi?", isPresented: $confirmForget) {
            Button("Sıfırla", role: .destructive) { hp.forgetDeviceSettings(); nickname = "" }
        }
    }

    private var brandDefaultTitle: String {
        if let d = hp.brandMatch?.behavior.autoPullDefault {
            return String(format: L("Marka varsayılanı (%@)"), d ? L("Açık") : L("Kapalı"))
        }
        return String(format: L("Genel ayar (%@)"), ProfileStore.shared.autoPullAudio ? L("Açık") : L("Kapalı"))
    }

    private func saveNickname() {
        let n = nickname.trimmingCharacters(in: .whitespaces)
        hp.updateDeviceSettings { $0.nickname = n.isEmpty ? nil : n }
    }
}

// MARK: - Brand welcome

struct BrandWelcomeView: View {
    @EnvironmentObject var hp: HeadphoneController
    var match: BrandMatch? = nil

    var body: some View {
        if let match = match ?? hp.welcomeMatch { content(for: match) }
    }

    private func content(for match: BrandMatch) -> some View {
        VStack(spacing: 18) {
            ZStack {
                Circle().fill(.tint.opacity(0.16)).frame(width: 96, height: 96)
                Image(systemName: match.model?.form.symbol ?? "headphones")
                    .font(.system(size: 42, weight: .medium)).foregroundStyle(.tint)
            }
            .accessibilityHidden(true)
            VStack(spacing: 6) {
                BrandEyebrow(match: match)
                Text(String(format: L("%@ için hazır"), match.model?.name ?? match.brand.displayName))
                    .font(.title2.weight(.bold)).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                SupportBadgeView(badge: hp.supportBadge)
            }
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(points(for: match).enumerated()), id: \.offset) { _, p in
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: p.0).foregroundStyle(.tint).frame(width: 22).accessibilityHidden(true)
                        Text(verbatim: p.1).fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .frame(maxWidth: 380, alignment: .leading)
            Button {
                hp.markWelcomed()
            } label: {
                Text("Başla").frame(minWidth: 160)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .keyboardShortcut(.defaultAction)
        }
        .padding(28)
        .frame(width: 460)
        .brandTint(match)
    }

    private func points(for match: BrandMatch) -> [(String, String)] {
        var p: [(String, String)] = []
        let b = match.behavior
        switch hp.supportBadge {
        case .tested:
            p.append(("slider.horizontal.3", L("Gürültü modu, ekolayzer, tuşlar ve çoklu bağlantı Mac'ten yönetilir.")))
        case .experimental, .adapter:
            p.append(("flask", L("Deneysel: kulaklık yanıt verirse ek bilgiler gösterilir. Bu model gerçek cihazda test edilmedi.")))
        case .macOS, .planned:
            p.append(("laptopcomputer", L("Bağlantı, sesi Mac'e alma ve (macOS bildiriyorsa) pil buradan.")))
        }
        if let m = match.model, m.hasNoiseControl, hp.adapterKind != .sony {
            let names = m.listeningModes.map(match.brand.term(for:)).joined(separator: ", ")
            p.append(("ear.and.waveform", BrandFeatureMatrix.modesHint(names: names, hasSteps: m.buttonSteps?.switchMode != nil)))
        }
        if b.macOSManagesSwitching {
            p.append(("arrow.triangle.swap", match.model == nil && match.brand.id == "beats"
                      ? L("Bazı Beats modellerinde Apple cihazları arasında geçişi macOS yapar; otomatik Mac'e geçiş bu yüzden kapalı başlar.")
                      : L("Apple cihazları arasında geçişi macOS yapar; otomatik Mac'e geçiş bu yüzden kapalı başlar.")))
        } else if match.model?.multipoint == true {
            let howTo = match.model?.buttonSteps?.multipoint ?? match.brand.multipointHowTo
            if let howTo { p.append(("point.3.connected.trianglepath.dotted", howTo.steps)) }
        }
        if let pairing = match.model?.buttonSteps?.pairing ?? match.brand.pairingMode {
            p.append(("link", pairing.steps))
        }
        if let app = match.brand.companionApp, app.name.count < 40 {
            p.append(("app", L("Markanın uygulaması") + " · " + app.name))
        }
        p.append(("person.crop.circle", L("Takma ad, ses düzeyi ve mikrofon tercihi bu kulaklık için ayrı saklanır.")))
        return p
    }
}

// MARK: - Settings > Brands

struct BrandsSettingsSection: View {
    private var brands: [BrandProfile] {
        BrandCatalog.brands.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    var body: some View {
        Section {
            ForEach(brands) { brand in
                BrandRow(brand: brand)
            }
        } header: {
            Text("Markalar")
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                Text("Adaptör ayarları kulaklık yeniden bağlanınca geçerli olur. Soundcore, Jabra ve AirPods'un kontrol protokolü kapalı; resmi açık doküman çıkınca eklenecek.")
                    .font(.caption).foregroundStyle(.secondary)
                ReportModelLink()
            }
        }
        ExperimentalBrandAdaptersSection()
    }
}

private struct BrandRow: View {
    let brand: BrandProfile
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        DisclosureGroup {
            VStack(alignment: .leading, spacing: 6) {
                switch brand.id {
                case "sony": BrandAdapterToggle(kind: .sony)
                case "google": BrandAdapterToggle(kind: .fastPair)
                case "sennheiser": BrandAdapterToggle(kind: .sennheiser)
                case "bose": BrandAdapterToggle(kind: .bose)
                case "nothing": NothingUnsupportedNote()
                default: EmptyView()
                }
                ForEach(brand.models) { m in
                    BadgedRow(badge: SupportBadge.of(brand: brand, model: m)) {
                        Image(systemName: m.form.symbol).foregroundStyle(.secondary).frame(width: 18).accessibilityHidden(true)
                        Text(verbatim: m.name)
                        Spacer()
                        if m.hasNoiseControl { Image(systemName: "ear.and.waveform").help(L("Gürültü engelleme")).accessibilityLabel(L("Gürültü engelleme")) }
                        if m.multipoint == true { Image(systemName: "point.3.connected.trianglepath.dotted").help(L("Çoklu bağlantı")).accessibilityLabel(L("Çoklu bağlantı")) }
                        if m.googleFastPair == true { Image(systemName: "bolt.horizontal.circle").help(L("Google Fast Pair")).accessibilityLabel(L("Google Fast Pair")) }
                    }
                    .font(.callout)
                    .foregroundStyle(.secondary)
                }
                if let note = BrandBehavior.closedProtocolNote(brandID: brand.id) {
                    Text(verbatim: note).font(.caption).foregroundStyle(.tertiary).fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 4)
        } label: {
            BadgedRow(badge: SupportBadge.of(BrandBehavior.of(brand.id))) {
                Circle().fill(BrandAccent.color(hex: brand.accentHex, dark: scheme == .dark) ?? .secondary).frame(width: 10, height: 10)
                Text(verbatim: brand.displayName)
                Spacer()
                Text(String(format: L("%d model"), brand.models.count)).font(.caption).foregroundStyle(.secondary)
            }
        }
    }
}

/// A row that ends with a support badge; the badge gets its own line when the texts need the width.
private struct BadgedRow<Content: View>: View {
    let badge: SupportBadge
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                content.lineLimit(1)
                SupportBadgeView(badge: badge)
            }
            VStack(alignment: .trailing, spacing: 4) {
                HStack(spacing: 8) { content }
                SupportBadgeView(badge: badge, lines: 2)
            }
        }
    }
}

private struct BrandAdapterToggle: View {
    let kind: AdapterKind
    @AppStorage private var enabled: Bool

    init(kind: AdapterKind) {
        self.kind = kind
        if kind == .sony {
            _enabled = AppStorage(wrappedValue: true, AdapterRegistry.sonyEnabledKey)
        } else {
            _enabled = AppStorage(wrappedValue: ExperimentalAdapters.isEnabled(kind),
                                  "\(ExperimentalAdapters.defaultsKey).\(kind.rawValue)")
        }
    }

    var body: some View {
        switch kind {
        case .sony:
            Toggle("Sony kontrol adaptörü", isOn: $enabled)
        case .fastPair:
            Toggle(isOn: $enabled) {
                VStack(alignment: .leading) {
                    Text("Google Fast Pair verisini oku (deneysel)")
                    Text("Fast Pair mesaj kanalı sunan kulaklıklardan pil, model ve gürültü modu bilgisini yalnız okumayı dener; kulaklığa ayar yazmaz. Sony sürücüsü açıkken Sony kulaklıklar Sony sürücüsünde kalır. Donanımda test edilmedi.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        case .sennheiser:
            Toggle(isOn: $enabled) {
                VStack(alignment: .leading) {
                    HStack { Text("Sennheiser verisini oku ve kontrol et"); ExperimentalBadge() }
                    Text("MOMENTUM 4'te pil, model, gürültü modları, bas güçlendirme ve 5 bantlı EQ'yu okur; bunları değiştirmeyi dener. Yalnız kaynaklarda cihazda gözlenmiş komutlar gönderilir. Donanımda test edilmedi.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        case .bose:
            Toggle(isOn: $enabled) {
                VStack(alignment: .leading) {
                    HStack { Text("Bose verisini oku ve kontrol et"); ExperimentalBadge() }
                    Text("Pil, mod, EQ ve etkin kaynağı okur; modu, EQ'yu ve sesin hangi cihazda çalacağını değiştirmeyi dener. Kimlik doğrulaması gerektiren komutlar gönderilmez. Donanımda test edilmedi.")
                        .font(.caption).foregroundStyle(.secondary)
                }
            }
        case .generic, .huawei, .technics, .jbl, .samsung, .cmf, .redmi, .qcy, .realme:   // the brand adapters: ExperimentalBrandAdaptersSection
            EmptyView()
        }
    }
}

/// Nothing / CMF: Mac control only for CMF Buds Pro 2, from a capture-based MIT source. The commands of
/// the old adapter could not be traced to a verifiable source (docs/protocols/nothing-cmf.md).
struct NothingUnsupportedNote: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Nothing ve CMF: yalnız CMF Buds Pro 2 (deneysel)")
            Text("CMF Buds Pro 2, Deneysel marka adaptörleri bölümünden açılır. Diğer modellerde bağlantı, ses ve pil macOS üzerinden çalışır; modu kulaklığın tuşundan ya da markanın telefon uygulamasından değiştir.")
                .font(.caption).foregroundStyle(.secondary)
        }
    }
}

// MARK: - Demo picker

struct BrandDemoMenu: View {
    @EnvironmentObject var hp: HeadphoneController

    private var brands: [BrandProfile] {
        BrandCatalog.brands.sorted { $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending }
    }

    var body: some View {
        Menu("Demo modunu dene") {
            Button("Sony WH-1000XM5") { hp.startDemo() }
            Divider()
            ForEach(brands) { brand in
                Menu(brand.displayName) {
                    ForEach(brand.models) { m in
                        Button(m.name) { hp.startDemo(brandID: brand.id, modelID: m.id) }
                    }
                }
            }
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }
}
