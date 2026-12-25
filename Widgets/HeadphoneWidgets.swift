import AppIntents
import SwiftUI
import WidgetKit

@main
struct HeadphoneWidgetBundle: WidgetBundle {
    var body: some Widget {
        StatusWidget()
        controls
    }

    @WidgetBundleBuilder
    private var controls: some Widget {
        if #available(macOS 26.0, *) {
            NoiseModeControl()
            NoiseCancellingControl()
            PlayOnMacControl()
        }
    }
}

// MARK: - Timeline

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let s: WidgetSnapshot
}

struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry { SnapshotEntry(date: .now, s: .sample) }
    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(SnapshotEntry(date: .now, s: context.isPreview ? .sample : WidgetSnapshot.current()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let s = WidgetSnapshot.current()
        completion(Timeline(entries: [SnapshotEntry(date: .now, s: s)], policy: s.nextCheck(after: .now).map { .after($0) } ?? .never))
    }
}

extension WidgetSnapshot {
    static var sample: WidgetSnapshot {
        var s = WidgetSnapshot()
        s.appRunning = true; s.connected = true; s.deviceName = "WH-1000XM5"; s.battery = 72
        s.mode = "noiseCancelling"; s.hoursLeft = 21.5
        s.profiles = [ProfileSummary(id: UUID(), name: String(localized: "Ofis"), symbol: "briefcase.fill"),
                      ProfileSummary(id: UUID(), name: String(localized: "Yolda"), symbol: "figure.walk"),
                      ProfileSummary(id: UUID(), name: String(localized: "Odak"), symbol: "brain.head.profile")]
        return s
    }
}

enum ModeInfo {
    static func title(_ raw: String?) -> LocalizedStringKey {
        switch raw {
        case "noiseCancelling": return "Gürültü Engelleme"
        case "ambient": return "Ortam Sesi"
        case "off": return "Kapalı"
        case WidgetSnapshot.unknownMode: return "Gürültü modu"
        default: return "Bağlı değil"
        }
    }
    static func symbol(_ raw: String?) -> String {
        switch raw {
        case "noiseCancelling": return "person.wave.2.fill"
        case "ambient": return "ear.fill"
        case "off": return "circle.slash"
        case WidgetSnapshot.unknownMode: return "headphones"
        default: return "headphones.slash"
        }
    }
}

func percent(_ n: Int) -> String { String(format: String(localized: "%%%d"), n) }

// MARK: - Status widget

struct StatusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "status", provider: SnapshotProvider()) { entry in
            StatusWidgetView(s: entry.s)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "\(AppGroup.urlScheme)://open"))
        }
        .configurationDisplayName("Kulaklık")
        .description("Pil, gürültü modu ve profiller.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct StatusWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let s: WidgetSnapshot

    var body: some View {
        if !s.connected {
            VStack(spacing: 8) {
                Image(systemName: "headphones.slash").font(.title).foregroundStyle(.secondary).accessibilityHidden(true)
                Text(s.appRunning ? "Kulaklık bağlı değil" : "Uygulamayı açın")
                    .font(.caption).foregroundStyle(.secondary).multilineTextAlignment(.center)
            }
        } else if family == .systemSmall {
            small
        } else {
            medium
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: s.deviceName).font(.caption.weight(.semibold)).lineLimit(2).minimumScaleFactor(0.8)
                if let b = s.battery {
                    HStack(spacing: 3) {
                        if s.charging { Image(systemName: "bolt.fill").foregroundStyle(.green).accessibilityLabel(Text("Şarj oluyor")) }
                        Text(verbatim: percent(b)).font(.system(.title, design: .rounded).weight(.bold))
                    }
                }
                if s.earbuds, let l = s.left, let r = s.right {
                    let buds = String(localized: "Sol") + " \(l) · " + String(localized: "Sağ") + " \(r)"
                    let box = s.caseLevel.map { "▢ \($0)" }
                    ViewThatFits(in: .horizontal) {
                        Text(verbatim: [buds, box].compactMap { $0 }.joined(separator: " · ")).lineLimit(1)
                        VStack(alignment: .leading, spacing: 0) {
                            Text(verbatim: buds).lineLimit(1).minimumScaleFactor(0.7)
                            if let box { Text(verbatim: box).lineLimit(1) }
                        }
                    }
                    .font(.caption2).foregroundStyle(.secondary)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text(verbatim: buds + (s.caseLevel.map { " · " + String(localized: "Kutu") + " \($0)" } ?? "")))
                } else if let left = s.hoursLeftText {
                    Text(verbatim: "≈ " + left).font(.caption2).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
    }

    private var small: some View {
        VStack(alignment: .leading) {
            header
            Spacer(minLength: 4)
            if s.caps.contains(.noiseControl) {
                Button(intent: CycleNoiseModeIntent()) {
                    ButtonLabel(title: ModeInfo.title(s.shownMode), symbol: ModeInfo.symbol(s.shownMode))
                }
                .tint(.accentColor)
            } else {
                playOnMac
            }
        }
    }

    /// Headphones with basic controls only (no vendor protocol): the one action that works everywhere.
    private var playOnMac: some View {
        Button(intent: PlayOnMacIntent()) {
            ButtonLabel(title: "Sesi Mac'e al", symbol: "laptopcomputer")
        }
        .tint(.accentColor)
    }

    private var medium: some View {
        HStack(spacing: 14) {
            header.frame(width: 110)
            VStack(spacing: 6) {
                if !s.caps.contains(.noiseControl) {
                    playOnMac
                    Label("Temel kontroller", systemImage: "circle.lefthalf.filled")
                        .font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                } else {
                HStack(spacing: 6) {
                    ForEach(["noiseCancelling", "ambient", "off"], id: \.self) { m in
                        Button(intent: SetNoiseModeIntent(mode: NoiseModeOption(rawValue: m)!)) {
                            Image(systemName: ModeInfo.symbol(m)).frame(maxWidth: .infinity, minHeight: 22)
                        }
                        .tint(s.mode == m ? .accentColor : .gray)
                        .accessibilityLabel(Text(ModeInfo.title(m)))
                        .accessibilityAddTraits(s.mode == m ? .isSelected : [])
                    }
                }
                ForEach(s.profiles.prefix(2)) { p in
                    Button(intent: ApplyProfileIntent(profile: ProfileEntity(p))) {
                        Label(p.name, systemImage: p.symbol).font(.caption).lineLimit(1)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .tint(s.activeProfile == p.id ? .accentColor : .gray)
                    .accessibilityAddTraits(s.activeProfile == p.id ? .isSelected : [])
                }
                }
            }
        }
    }
}

/// One line, a little smaller if needed, else two lines: long translations are never cut.
private struct ButtonLabel: View {
    let title: LocalizedStringKey
    let symbol: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            Label(title, systemImage: symbol).font(.caption.weight(.semibold)).lineLimit(1)
            Label(title, systemImage: symbol).font(.system(size: 9, weight: .semibold)).lineLimit(1)
            Label(title, systemImage: symbol).font(.system(size: 8, weight: .semibold)).lineLimit(1)
            Label(title, systemImage: symbol).font(.system(size: 9, weight: .semibold)).lineLimit(2).minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Control Center (macOS 26)

@available(macOS 26.0, *)
struct ModeValueProvider: ControlValueProvider {
    var previewValue: String { "noiseCancelling" }
    func currentValue() async throws -> String { WidgetSnapshot.current().shownMode ?? "" }
}

@available(macOS 26.0, *)
struct NoiseModeControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "control.mode", provider: ModeValueProvider()) { mode in
            ControlWidgetButton(action: CycleNoiseModeIntent()) {
                Label(ModeInfo.title(mode), systemImage: ModeInfo.symbol(mode))
            }
        }
        .displayName("Gürültü modu")
        .description("Gürültü engelleme, ortam sesi ve kapalı arasında geçer.")
    }
}

@available(macOS 26.0, *)
struct NoiseCancellingControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "control.nc", provider: ModeValueProvider()) { mode in
            ControlWidgetToggle("Gürültü engelleme", isOn: mode == "noiseCancelling", action: SetNoiseCancellingIntent()) { isOn in
                // Just switched off: ambient sound follows. Otherwise the real mode, which can also be "off".
                let shown = isOn ? "noiseCancelling" : mode == "noiseCancelling" ? "ambient" : mode
                Label(ModeInfo.title(shown), systemImage: ModeInfo.symbol(shown))
            }
        }
        .displayName("Gürültü engelleme")
        .description("Açıkken gürültü engelleme, kapalıyken ortam sesi.")
    }
}

@available(macOS 26.0, *)
struct PlayOnMacControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "control.playOnMac") {
            ControlWidgetButton(action: PlayOnMacIntent()) {
                Label("Sesi Mac'e al", systemImage: "laptopcomputer")
            }
        }
        .displayName("Sesi Mac'e al")
        .description("Kulaklığın sesini bu Mac'e geçirir.")
    }
}
