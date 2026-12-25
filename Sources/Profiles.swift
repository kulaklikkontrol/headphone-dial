import AppKit
import AppIntents
import CoreAudio
@preconcurrency import IOBluetooth
import SwiftUI

// MARK: - Profiles

/// A named set of headphone settings. `nil` fields are left unchanged when the profile is applied.
struct HeadphoneProfile: Codable, Identifiable, Hashable {
    var id = UUID()
    var name: String
    var symbol: String
    var noiseMode: ListeningMode?
    var ambientLevel: Int?
    var focusOnVoice: Bool?
    var eqPreset: Int?
    var eqSteps: [Int]?          // custom bands (Clear Bass first on 5-band models), only for editable presets
    var speakToChat: Bool?

    /// The editor shows a level and a focus for ambient sound; what it shows is what is saved.
    mutating func fillAmbientValues() {
        guard noiseMode == .ambient else { return }
        if ambientLevel == nil { ambientLevel = 10 }
        if focusOnVoice == nil { focusOnVoice = false }
    }

    var summary: ProfileSummary { ProfileSummary(id: id, name: name, symbol: symbol) }

    /// One-line description for lists.
    var detail: String {
        var parts: [String] = []
        if let m = noiseMode {
            parts.append(m == .ambient && ambientLevel != nil ? "\(m.title) \(ambientLevel!)" : m.title)
        }
        if let e = eqPreset { parts.append("EQ: " + EqualizerPreset(number: UInt8(clamping: e)).title) }
        // No-break space: the mark never wraps to a line of its own.
        if let s = speakToChat { parts.append(L("Konuşarak Sohbet") + (s ? "\u{00A0}✓" : "\u{00A0}✕")) }
        return parts.isEmpty ? L("Ayar seçilmedi") : parts.joined(separator: " · ")
    }

    static let symbols = ["briefcase.fill", "tram.fill", "figure.walk", "brain.head.profile", "video.fill",
                          "moon.fill", "airplane", "music.note", "book.fill", "gamecontroller.fill",
                          "cup.and.saucer.fill", "house.fill"]

    /// What VoiceOver says for a symbol in the profile editor.
    static func symbolName(_ symbol: String) -> String {
        switch symbol {
        case "briefcase.fill": return L("Evrak çantası")
        case "tram.fill": return L("Tramvay")
        case "figure.walk": return L("Yürüyen kişi")
        case "brain.head.profile": return L("Beyin")
        case "video.fill": return L("Video kamera")
        case "moon.fill": return L("Ay")
        case "airplane": return L("Uçak")
        case "music.note": return L("Müzik notası")
        case "book.fill": return L("Kitap")
        case "gamecontroller.fill": return L("Oyun kumandası")
        case "cup.and.saucer.fill": return L("Fincan")
        case "house.fill": return L("Ev")
        default: return symbol
        }
    }

    private static let defaultNames: [(key: String, symbol: String)] = [
        ("Ofis", "briefcase.fill"), ("Yolda", "figure.walk"), ("Odak", "brain.head.profile"), ("Görüşme", "video.fill")
    ]

    /// The names of the built-in profiles are saved in the language of the first launch. One the user
    /// never renamed (still a built-in name in some language, with its own symbol) follows the app language.
    static func relocalized(_ p: HeadphoneProfile, bundle: Bundle = .main) -> HeadphoneProfile {
        guard let d = defaultNames.first(where: { $0.symbol == p.symbol }) else { return p }
        let known = bundle.localizations.compactMap { lang -> String? in
            guard let path = bundle.path(forResource: lang, ofType: "lproj"), let table = Bundle(path: path) else { return nil }
            return table.localizedString(forKey: d.key, value: nil, table: nil)
        }
        guard p.name == d.key || known.contains(p.name) else { return p }
        var out = p
        out.name = bundle.localizedString(forKey: d.key, value: nil, table: nil)
        return out
    }

    static func defaults() -> [HeadphoneProfile] {
        [
            HeadphoneProfile(name: L("Ofis"), symbol: "briefcase.fill", noiseMode: .noiseCancelling, speakToChat: true),
            HeadphoneProfile(name: L("Yolda"), symbol: "figure.walk", noiseMode: .ambient, ambientLevel: 12,
                             focusOnVoice: false, speakToChat: false),
            HeadphoneProfile(name: L("Odak"), symbol: "brain.head.profile", noiseMode: .noiseCancelling, speakToChat: false),
            HeadphoneProfile(name: L("Görüşme"), symbol: "video.fill", noiseMode: .ambient, ambientLevel: 10,
                             focusOnVoice: true, speakToChat: false),
        ]
    }
}

// MARK: - Automation rules

enum RuleTrigger: Codable, Hashable {
    case call                                   // a microphone is in use
    case appRunning(bundleID: String, name: String)
    case screenLocked

    var title: String {
        switch self {
        case .call: return L("Görüşme sırasında (mikrofon kullanılırken)")
        case .appRunning(_, let name): return String(format: L("%@ açıkken"), name)
        case .screenLocked: return L("Ekran kilitliyken")
        }
    }
    /// Without the app's name: the log goes into the diagnostics report.
    var kind: String {
        if case .appRunning = self { return L("Bir uygulama açıkken") }
        return title
    }
    var symbol: String {
        switch self {
        case .call: return "phone.fill"
        case .appRunning: return "app.fill"
        case .screenLocked: return "lock.fill"
        }
    }
}

struct AutomationRule: Codable, Identifiable, Hashable {
    var id = UUID()
    var trigger: RuleTrigger
    var profileID: UUID
    var enabled = true
}

// MARK: - Store + engine

struct ProfileDraft: Identifiable {
    var profile: HeadphoneProfile
    var isNew: Bool
    var id: UUID { profile.id }
}

/// Keeps profiles and rules, and watches the Mac (calls, apps, lock, playback) to apply them.
@MainActor
final class ProfileStore: ObservableObject {
    static let shared = ProfileStore()

    @Published var profiles: [HeadphoneProfile] = [] { didSet { save() } }
    @Published var rules: [AutomationRule] = [] { didSet { save(); evaluateAll() } }
    @AppStorage("autoPullAudio") var autoPullAudio = false
    @AppStorage("automationEnabled") var automationEnabled = true
    @AppStorage("restoreAfterRule") var restoreAfterRule = true

    /// Profile applied last (by hand or by a rule).
    @Published var activeProfileID: UUID?
    @Published private(set) var activeRuleIDs: [UUID] = []
    @Published private(set) var micInUse = false
    @Published private(set) var macOutputRunning = false
    /// The profile open in the editor; kept here so that a lost connection does not close it.
    @Published var draft: ProfileDraft?

    /// What rules did to one pair of headphones.
    private struct RuleRecord {
        /// The settings from before the first rule.
        var baseline: HeadphoneProfile?
        /// Kept beside it: a profile has these only in ambient mode, but a rule changes them in any mode.
        var ambient: (level: Double, focusOnVoice: Bool)?
        /// The rule and the profile the headphones got last.
        var rule: UUID?
        var profile: UUID?
        /// `SonyCommandLane.resets` when the last change was sent; nil once the headphones have all of it.
        var sentAt: Int?
    }
    private var ruleRecords: [String: RuleRecord] = [:]
    private var screenLocked = false
    private var timer: Timer?
    private var micStreak = 0
    private var recentProcs: [pid_t: Date] = [:]
    private var pullPids: Set<pid_t> = []
    private var pullAt: Date?
    private var lastOutSig = ""
    private var outPrimed = false
    private var lastPull = Date.distantPast
    private var genericOutRunning = false
    private var genericPullAt: Date?
    private var loaded = false

    private var hp: HeadphoneController { HeadphoneController.shared }

    private init() {
        let d = AppGroup.defaults
        if let data = d.data(forKey: "profiles"), let p = try? JSONDecoder().decode([HeadphoneProfile].self, from: data) {
            profiles = p.map { HeadphoneProfile.relocalized($0) }
        } else {
            profiles = HeadphoneProfile.defaults()
        }
        if let data = d.data(forKey: "rules"), let r = try? JSONDecoder().decode([AutomationRule].self, from: data) {
            rules = r
        }
        loaded = true
    }

    private func save() {
        guard loaded else { return }
        let d = AppGroup.defaults
        if let data = try? JSONEncoder().encode(profiles) { d.set(data, forKey: "profiles") }
        if let data = try? JSONEncoder().encode(rules) { d.set(data, forKey: "rules") }
        WidgetBridge.shared.setNeedsUpdate()        // also gives Siri the new names
    }

    func profile(_ id: UUID) -> HeadphoneProfile? { profiles.first { $0.id == id } }

    // MARK: Applying

    func apply(_ profile: HeadphoneProfile) {
        // Profiles hold device settings (ANC, EQ…): passive on headphones with basic controls only.
        // Without a connection nothing would be sent, so it must not be shown as active either.
        guard hp.state == .connected, hp.controlLevel == .full else { return }
        hp.apply(profile)
        activeProfileID = profile.id
    }

    func applyNext() {
        guard !profiles.isEmpty else { return }
        let i = profiles.firstIndex { $0.id == activeProfileID }.map { ($0 + 1) % profiles.count } ?? 0
        apply(profiles[i])
    }

    func save(_ edited: HeadphoneProfile) {
        if let i = profiles.firstIndex(where: { $0.id == edited.id }) { profiles[i] = edited } else { profiles.append(edited) }
    }

    func addFromCurrent(name: String, symbol: String) -> HeadphoneProfile {
        var p = hp.captureProfile()
        p.name = name
        p.symbol = symbol
        profiles.append(p)
        return p
    }

    // MARK: Watching

    func start() {
        guard timer == nil else { return }
        let ws = NSWorkspace.shared.notificationCenter
        for name in [NSWorkspace.didLaunchApplicationNotification, NSWorkspace.didTerminateApplicationNotification] {
            ws.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.evaluateAll() }
            }
        }
        let dnc = DistributedNotificationCenter.default()
        dnc.addObserver(forName: .init("com.apple.screenIsLocked"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.screenLocked = true; self?.evaluateAll() }
        }
        dnc.addObserver(forName: .init("com.apple.screenIsUnlocked"), object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.screenLocked = false; self?.evaluateAll() }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        evaluateAll()                       // an app of a rule can already be open
    }

    private func tick() {
        hp.keepMacMicrophoneIfAsked()
        // Microphone in use → call (debounced: 2 polls on, 3 polls off).
        let mic = AudioDevices.isRunning(AudioDevices.defaultDevice(input: true))
        micStreak = mic ? max(1, micStreak + 1) : min(-1, micStreak - 1)
        if micStreak >= 2 && !micInUse { micInUse = true; evaluateAll() }
        if micStreak <= -3 && micInUse { micInUse = false; evaluateAll() }
        applyActiveRule()

        // Mac playback through the headphones.
        let outDev = AudioDevices.defaultDevice(input: false)
        let outIsHeadphones = hp.state == .connected && !hp.isDemo
            && AudioDevices.name(outDev).map { $0.localizedCaseInsensitiveContains(hp.deviceName) || hp.deviceName.localizedCaseInsensitiveContains($0) } == true
        let running = outIsHeadphones && AudioDevices.isRunning(outDev)
        // A new process starting audio output (macOS 14.4+) catches playback even while another
        // app (a browser, a game) keeps the device open; older systems use the device's running edge.
        // Processes that played within the last minute are not "new" (browsers and games flicker).
        let procs = AudioDevices.outputProcesses()
        let now = Date()
        let newProcs = (procs ?? []).filter { pid in recentProcs[pid].map { now.timeIntervalSince($0) > 60 } ?? true }
        for pid in procs ?? [] { recentProcs[pid] = now }
        recentProcs = recentProcs.filter { now.timeIntervalSince($0.value) < 120 }
        // Ignore the first reading after launch and the stream restarts macOS does for ~8 s after
        // the headphones switch source.
        let settling = !outPrimed || Date().timeIntervalSince(hp.lastSourceChange) < 8
        outPrimed = true
        let started = running && (!newProcs.isEmpty || !macOutputRunning)
        #if DEBUGPROBE
        let sig = "\(AudioDevices.name(outDev) ?? "nil") hp=\(outIsHeadphones) run=\(running) new=\(newProcs) settling=\(settling)"
        if sig != lastOutSig { lastOutSig = sig; hp.log("out: " + sig) }
        #endif
        macOutputRunning = running
        if started && !settling && pullAt == nil {
            hp.refreshPairedDevices()                                           // learn who is playing
            pullAt = Date().addingTimeInterval(1.5)
            pullPids = newProcs
        }
        if let at = pullAt, Date() >= at {
            pullAt = nil
            // Still playing ~2 s later (a short system sound does not count).
            let stillPlaying = pullPids.isEmpty || !pullPids.isDisjoint(with: procs ?? [])
            if running && !settling && stillPlaying { pullAudioIfNeeded() }
        }

        genericAutoSwitch(macPlaying: AudioDevices.isRunning(outDev), settling: settling)

        ListeningStats.shared.tick(seconds: 2, connected: hp.state == .connected && !hp.isDemo,
                                   playing: running, volume: running ? hp.systemVolume : nil)
    }

    /// Headphones that are not connected to this Mac (any brand, with or without a brand adapter): when
    /// audio starts on the Mac, ask macOS to connect them and route the sound there.
    private func genericAutoSwitch(macPlaying: Bool, settling: Bool) {
        guard hp.effectiveAutoPull, hp.canAutoSwitchToMac else {
            genericOutRunning = macPlaying
            genericPullAt = nil
            return
        }
        if macPlaying && !genericOutRunning && !settling { genericPullAt = Date().addingTimeInterval(1.5) }
        if !macPlaying { genericPullAt = nil }
        genericOutRunning = macPlaying
        if let at = genericPullAt, Date() >= at {
            genericPullAt = nil
            hp.macPlaybackStarted { ReviewPrompt.shared.autoSwitchStarted() }
        }
    }

    /// Moves headphone playback to this Mac when something starts playing here.
    func pullAudioIfNeeded() {
        #if DEBUGPROBE
        let m = hp.thisMacInDeviceList
        hp.log("pull? enabled=\(autoPullAudio) since=\(Int(Date().timeIntervalSince(lastPull))) mac=\(m?.name ?? "nil") c=\(m?.connected ?? false) p=\(m?.playing ?? false) anyPlaying=\(hp.pairedDevices.contains { $0.playing })")
        #endif
        guard hp.effectiveAutoPull, Date().timeIntervalSince(lastPull) > 15,
              let mac = hp.thisMacInDeviceList, mac.connected, !mac.playing,
              hp.pairedDevices.contains(where: { $0.playing }) else { return }
        lastPull = Date()
        hp.log(L("Mac'te ses başladı → ses Mac'e alınıyor"))
        ReviewPrompt.shared.autoSwitchStarted()
        hp.switchPlayback(to: mac)
    }

    private func isActive(_ t: RuleTrigger) -> Bool {
        switch t {
        case .call: return micInUse
        case .screenLocked: return screenLocked
        case .appRunning(let id, _):
            return NSWorkspace.shared.runningApplications.contains { $0.bundleIdentifier == id }
        }
    }

    /// Applies the newest active rule's profile; restores the earlier settings when none is active.
    func evaluateAll() {
        guard loaded else { return }
        let nowActive = automationEnabled ? rules.filter { $0.enabled && isActive($0.trigger) }.map(\.id) : []
        let started = nowActive.filter { !activeRuleIDs.contains($0) }
        let kept = activeRuleIDs.filter { nowActive.contains($0) }
        let order = kept + started
        if order != activeRuleIDs { activeRuleIDs = order }
        applyActiveRule()
    }

    /// Gives the headphones the newest active rule's profile, and their earlier settings back once no
    /// rule is active. A rule can start or end while the headphones are away (or have not reported
    /// their settings yet, so there is nothing to restore later); the regular check then catches up. The
    /// same goes for a change that was lost because the connection ended before it was acknowledged.
    func applyActiveRule() {
        guard hp.settingsReported, hp.controlLevel == .full else { return }
        let connection = hp.sonyLane.resets
        var record = ruleRecords[hp.currentAddress] ?? RuleRecord()
        defer { ruleRecords[hp.currentAddress] = record }
        if let sentAt = record.sentAt {
            record.sentAt = nil
            if sentAt != connection {
                record.rule = nil               // may not have arrived: once more
            } else if record.rule == nil {
                record.baseline = nil           // the earlier settings are back
            }
        }
        if let top = activeRuleIDs.last, let rule = rules.first(where: { $0.id == top }), let p = profile(rule.profileID) {
            guard record.rule != top || record.profile != p.id else { return }
            if record.baseline == nil {
                record.baseline = hp.captureProfile()
                record.ambient = (hp.ambientLevel, hp.focusOnVoice)
            }
            record.rule = top
            record.profile = p.id
            record.sentAt = connection
            hp.log(String(format: L("Kural etkin: %@ → %@"), rule.trigger.kind, p.detail))
            apply(p)
        } else if activeRuleIDs.isEmpty, let base = record.baseline {
            record.rule = nil
            guard restoreAfterRule else { record.baseline = nil; return }
            record.sentAt = connection
            hp.log(L("Kural bitti → önceki ayarlar geri yüklendi"))
            if let ambient = record.ambient { (hp.ambientLevel, hp.focusOnVoice) = ambient }
            hp.apply(base)
            activeProfileID = nil
        }
    }

    /// Tests share this store: none may see what an earlier one applied.
    func forgetRuleRecords() { ruleRecords = [:] }
}

// MARK: - CoreAudio helpers (sandbox-safe; reading these needs no microphone permission)

enum AudioDevices {
    static func defaultDevice(input: Bool) -> AudioObjectID? {
        var id = AudioObjectID(kAudioObjectUnknown)
        var size = UInt32(MemoryLayout<AudioObjectID>.size)
        var addr = AudioObjectPropertyAddress(
            mSelector: input ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        let st = AudioObjectGetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil, &size, &id)
        return st == noErr && id != kAudioObjectUnknown ? id : nil
    }

    /// True while any process uses the device.
    static func isRunning(_ dev: AudioObjectID?) -> Bool {
        guard let dev else { return false }
        var running: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyDeviceIsRunningSomewhere,
                                              mScope: kAudioObjectPropertyScopeGlobal,
                                              mElement: kAudioObjectPropertyElementMain)
        return AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &running) == noErr && running != 0
    }

    /// PIDs of processes currently playing audio (other than this app); nil before macOS 14.4.
    static func outputProcesses() -> Set<pid_t>? {
        guard #available(macOS 14.4, *) else { return nil }
        let sys = AudioObjectID(kAudioObjectSystemObject)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyProcessObjectList,
                                              mScope: kAudioObjectPropertyScopeGlobal,
                                              mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(sys, &addr, 0, nil, &size) == noErr, size > 0 else { return nil }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(sys, &addr, 0, nil, &size, &ids) == noErr else { return nil }
        let me = ProcessInfo.processInfo.processIdentifier
        var result = Set<pid_t>()
        for id in ids {
            var out: UInt32 = 0
            var pid: pid_t = 0
            var s4 = UInt32(MemoryLayout<UInt32>.size)
            var a = AudioObjectPropertyAddress(mSelector: kAudioProcessPropertyIsRunningOutput,
                                               mScope: kAudioObjectPropertyScopeGlobal,
                                               mElement: kAudioObjectPropertyElementMain)
            guard AudioObjectGetPropertyData(id, &a, 0, nil, &s4, &out) == noErr, out != 0 else { continue }
            a.mSelector = kAudioProcessPropertyPID
            var sp = UInt32(MemoryLayout<pid_t>.size)
            if AudioObjectGetPropertyData(id, &a, 0, nil, &sp, &pid) == noErr, pid != me { result.insert(pid) }
        }
        return result
    }

    static func name(_ dev: AudioObjectID?) -> String? {
        guard let dev else { return nil }
        var name: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioObjectPropertyName,
                                              mScope: kAudioObjectPropertyScopeGlobal,
                                              mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &name) == noErr, let name else { return nil }
        return name.takeRetainedValue() as String
    }

    static func all() -> [AudioObjectID] {
        let sys = AudioObjectID(kAudioObjectSystemObject)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDevices,
                                              mScope: kAudioObjectPropertyScopeGlobal,
                                              mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        guard AudioObjectGetPropertyDataSize(sys, &addr, 0, nil, &size) == noErr, size > 0 else { return [] }
        var ids = [AudioObjectID](repeating: 0, count: Int(size) / MemoryLayout<AudioObjectID>.size)
        guard AudioObjectGetPropertyData(sys, &addr, 0, nil, &size, &ids) == noErr else { return [] }
        return ids
    }

    static func hasOutput(_ dev: AudioObjectID) -> Bool {
        var addr = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreams,
                                              mScope: kAudioObjectPropertyScopeOutput,
                                              mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(dev, &addr, 0, nil, &size) == noErr && size > 0
    }

    static func uid(_ dev: AudioObjectID) -> String? {
        var uid: Unmanaged<CFString>?
        var size = UInt32(MemoryLayout<Unmanaged<CFString>?>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyDeviceUID,
                                              mScope: kAudioObjectPropertyScopeGlobal,
                                              mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &uid) == noErr, let uid else { return nil }
        return uid.takeRetainedValue() as String
    }

    static func isBluetooth(_ dev: AudioObjectID) -> Bool {
        var transport: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyTransportType,
                                              mScope: kAudioObjectPropertyScopeGlobal,
                                              mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &transport) == noErr else { return false }
        return transport == kAudioDeviceTransportTypeBluetooth || transport == kAudioDeviceTransportTypeBluetoothLE
    }

    @discardableResult
    static func setDefault(_ dev: AudioObjectID, input: Bool) -> Bool {
        var id = dev
        var addr = AudioObjectPropertyAddress(
            mSelector: input ? kAudioHardwarePropertyDefaultInputDevice : kAudioHardwarePropertyDefaultOutputDevice,
            mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        return AudioObjectSetPropertyData(AudioObjectID(kAudioObjectSystemObject), &addr, 0, nil,
                                          UInt32(MemoryLayout<AudioObjectID>.size), &id) == noErr
    }
}
