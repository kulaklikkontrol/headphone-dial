import Foundation

// Compiled into both the app and the widget extension.
//
// The app is the only process that talks to the headphones. It publishes a small snapshot of
// their state into the App Group so widgets / Control Center can draw it, and widgets send
// commands back through the App Group plus a Darwin notification.

enum AppGroup {
    /// Set by Info.plist (`$(TeamIdentifierPrefix)com.ruzgar.kulaklikkontrol`).
    static let id: String = {
        let v = Bundle.main.object(forInfoDictionaryKey: "AppGroupIdentifier") as? String ?? ""
        return v.isEmpty || v.hasPrefix("$(") ? "com.ruzgar.kulaklikkontrol" : v
    }()

    static let defaults: UserDefaults = UserDefaults(suiteName: id) ?? .standard
    static var commandNotification: String { id + ".command" }
    static let urlScheme = "kulaklikkontrol"
}

/// Tells widgets whether the app is really running. The app keeps a lock on a file in the App Group; the
/// system releases it however the app ends, also after a crash, when nobody corrects the snapshot.
final class AppLock {
    nonisolated(unsafe) static let shared = AppLock(file: groupFile)
    static var groupFile: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppGroup.id)?.appendingPathComponent("app.lock")
    }

    private let file: URL?
    private var descriptor: Int32 = -1
    private var holds = false

    init(file: URL?) { self.file = file }
    deinit { release() }

    /// App side; repeated calls are free. False when there is no lock to go by.
    @discardableResult
    func hold() -> Bool {
        if holds { return true }
        guard let file else { return false }
        if descriptor < 0 { descriptor = open(file.path, O_RDWR | O_CREAT | O_CLOEXEC, 0o600) }
        guard descriptor >= 0 else { return false }
        for attempt in 0..<5 {
            if flock(descriptor, LOCK_EX | LOCK_NB) == 0 { holds = true; return true }
            guard errno == EWOULDBLOCK else { return false }
            if attempt < 4 { usleep(5_000) }                    // a widget is looking at this moment
        }
        return true                                             // another copy of the app holds it
    }

    func release() {
        if descriptor >= 0 { close(descriptor) }
        descriptor = -1
        holds = false
    }

    /// Widget side: does a running app hold the lock?
    static func isHeld(_ file: URL? = groupFile) -> Bool {
        guard let file else { return false }
        let descriptor = open(file.path, O_RDONLY | O_CLOEXEC)
        guard descriptor >= 0 else { return false }
        defer { close(descriptor) }
        return flock(descriptor, LOCK_SH | LOCK_NB) != 0 && errno == EWOULDBLOCK
    }
}

struct ProfileSummary: Codable, Hashable, Identifiable {
    var id: UUID
    var name: String
    var symbol: String
}

struct PresetSummary: Codable, Hashable, Identifiable {
    var id: Int           // raw preset byte
    var title: String
}

/// What widgets and controls show.
struct WidgetSnapshot: Codable, Equatable {
    var connected = false
    var appRunning = false
    /// The app held its `AppLock` when it wrote this. false: no lock to go by; nil: written before 1.8 (42).
    var lockHeld: Bool?
    var deviceName = ""
    var battery: Int?
    var charging = false
    var left: Int?
    var right: Int?
    var caseLevel: Int?
    var mode: String?                 // ListeningMode raw value
    var earbuds = false
    var speakToChat: Bool?
    var eqPresetTitle: String?
    var eqPresets: [PresetSummary] = []
    var profiles: [ProfileSummary] = []
    /// Every profile, also while no headphones that take them are connected: for the choices in Shortcuts.
    var savedProfiles: [ProfileSummary]?
    var activeProfile: UUID?
    var hoursLeft: Double?
    /// nil in snapshots written before 1.2 (Sony only, everything available).
    var capabilities: HeadphoneCapabilities?
    var updated = Date.distantPast

    /// "21h", under an hour "25m".
    var hoursLeftText: String? {
        guard let h = hoursLeft else { return nil }
        if h.rounded() >= 1 { return Duration.seconds(h.rounded() * 3600).formatted(.units(allowed: [.hours], width: .narrow)) }
        return Duration.seconds(max(5, (h * 12).rounded() * 5) * 60).formatted(.units(allowed: [.minutes], width: .narrow))
    }

    var caps: HeadphoneCapabilities { capabilities ?? .full }
    var selectableProfiles: [ProfileSummary] { savedProfiles ?? profiles }

    func batteryLevel() throws -> Int {
        guard connected else { throw CommandError.notConnected }
        guard let battery else { throw CommandError.noBattery }
        return battery
    }

    /// Connected headphones whose mode is not known (not answered yet, or never reported to the Mac).
    static let unknownMode = "unknown"
    /// nil only while no headphones are connected.
    var shownMode: String? { connected ? (mode ?? Self.unknownMode) : nil }

    private static let key = "widgetSnapshot"

    static func load() -> WidgetSnapshot {
        guard let data = AppGroup.defaults.data(forKey: key),
              let s = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) else { return WidgetSnapshot() }
        return s
    }

    /// What a widget may show: `load()` alone still says "running" and "connected" after a crash.
    static func current() -> WidgetSnapshot { load().checked(appIsRunning: AppLock.isHeld()) }

    func checked(appIsRunning: @autoclosure () -> Bool) -> WidgetSnapshot {
        guard appRunning || connected, lockHeld != false, !appIsRunning() else { return self }
        var s = self
        s.appRunning = false
        s.connected = false
        return s
    }

    /// The app reloads the widgets when something changes. After a crash nobody does, so a widget that
    /// shows a running app looks again by itself.
    static let recheckInterval: TimeInterval = 15 * 60
    func nextCheck(after now: Date) -> Date? { appRunning ? now.addingTimeInterval(Self.recheckInterval) : nil }

    func save() {
        if let data = try? JSONEncoder().encode(self) { AppGroup.defaults.set(data, forKey: Self.key) }
    }
}

/// Commands from Shortcuts, widgets and Control Center.
enum RemoteCommand: Codable, Equatable {
    case setMode(String)
    case cycleMode
    case setNoiseCancelling(Bool)
    case setAmbientLevel(Int)
    case applyProfile(UUID)
    case setEqPreset(Int)
    case setSpeakToChat(Bool)
    case playOnMac
}

enum CommandChannel {
    /// Installed by the app at launch. When present, commands run in-process.
    nonisolated(unsafe) static var appHandler: (@MainActor (RemoteCommand) async throws -> Void)?

    private static let pendingKey = "pendingCommand"

    /// Runs the command in the app, or hands it to the running app from an extension.
    @MainActor
    static func send(_ command: RemoteCommand) async throws {
        if let appHandler {
            try await appHandler(command)
            return
        }
        guard WidgetSnapshot.current().appRunning else { throw CommandError.appNotRunning }
        if let data = try? JSONEncoder().encode(command) {
            AppGroup.defaults.set(data, forKey: pendingKey)
        }
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterPostNotification(center, CFNotificationName(AppGroup.commandNotification as CFString),
                                             nil, nil, true)
    }

    // MARK: App side

    nonisolated(unsafe) private static var observer: ((RemoteCommand) -> Void)?

    static func observe(_ handler: @escaping (RemoteCommand) -> Void) {
        observer = handler
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterAddObserver(center, nil, { _, _, _, _, _ in
            DispatchQueue.main.async { CommandChannel.takePending() }
        }, AppGroup.commandNotification as CFString, nil, .deliverImmediately)
    }

    private static func takePending() {
        guard let data = AppGroup.defaults.data(forKey: pendingKey),
              let cmd = try? JSONDecoder().decode(RemoteCommand.self, from: data) else { return }
        AppGroup.defaults.removeObject(forKey: pendingKey)
        observer?(cmd)
    }
}

enum CommandError: Error, CustomLocalizedStringResourceConvertible {
    case appNotRunning, notConnected, notSupported, notFound, noBattery

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .appNotRunning: return "Headphone Dial açık değil. Uygulamayı açıp tekrar deneyin."
        case .notConnected: return "Kulaklık bağlı değil."
        case .notSupported: return "Bu kulaklık bu ayarı desteklemiyor."
        case .notFound: return "Bulunamadı."
        case .noBattery: return "Bu kulaklık pil seviyesini bildirmiyor."
        }
    }
}
