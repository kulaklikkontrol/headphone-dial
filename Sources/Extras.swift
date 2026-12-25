import AppKit
import Carbon.HIToolbox
import ServiceManagement
import UserNotifications

// MARK: - App info

enum AppInfo {
    static var displayName: String {
        Bundle.main.localizedInfoDictionary?["CFBundleDisplayName"] as? String
            ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String
            ?? "Headphone Dial"
    }
    static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
    }
}

// MARK: - Dock and menu bar

/// Menu bar app (LSUIElement): no Dock icon unless the user asks for one.
@MainActor
enum AppPresence {
    nonisolated static let dockIconKey = "showDockIcon"
    nonisolated static let menuBarBatteryKey = "menuBarBattery"

    /// Set by the menu bar item, the only view that always exists.
    static var openMainWindow: (() -> Void)?

    nonisolated static func policy(defaults: UserDefaults = .standard) -> NSApplication.ActivationPolicy {
        defaults.bool(forKey: dockIconKey) ? .regular : .accessory
    }

    /// The text beside the menu bar icon; nil leaves the icon alone.
    nonisolated static func menuBarText(battery: Int?, connected: Bool, showsBattery: Bool) -> String? {
        guard showsBattery, connected, let battery else { return nil }
        return percentText(battery)
    }

    /// What VoiceOver reads for the menu bar icon: the app and what the symbol shows. The percentage is
    /// added when it is not written beside the icon.
    nonisolated static func menuBarDescription(connected: Bool, mode: ListeningMode?, battery: Int?, showsBattery: Bool) -> String {
        guard connected else { return ["Headphone Dial", L("Bağlı değil")].joined(separator: ", ") }
        let level = showsBattery ? nil : battery.map(percentText)
        return ["Headphone Dial", mode?.title ?? L("Bağlı"), level].compactMap { $0 }.joined(separator: ", ")
    }

    static func applyDockSetting() {
        let policy = policy()
        guard NSApp.activationPolicy() != policy else { return }
        NSApp.setActivationPolicy(policy)
    }

    /// From the settings switch: leaving `.regular` hides the app's windows, so bring them back.
    static func dockSettingChanged() {
        applyDockSetting()
        DispatchQueue.main.async { showMainWindow() }
    }

    static func showMainWindow() {
        if let window = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix("main") == true && ($0.isVisible || $0.isMiniaturized) }) {
            if window.isMiniaturized { window.deminiaturize(nil) }
            window.makeKeyAndOrderFront(nil)
        } else {
            openMainWindow?()
        }
        NSApp.activate(ignoringOtherApps: true)
    }
}

// MARK: - Launch at login

enum LoginItem {
    static var status: SMAppService.Status { SMAppService.mainApp.status }
    static var isEnabled: Bool { status == .enabled }
    static var needsApproval: Bool { status == .requiresApproval }
    static var approvalMessage: String { L("Sistem Ayarları → Genel → Giriş Öğeleri'nden uygulamaya izin verin.") }

    /// The switch and the line under it for what macOS has now (it can be changed in System Settings).
    static func shown(_ status: SMAppService.Status, message: String?) -> (on: Bool, message: String?) {
        switch status {
        case .enabled: return (true, nil)
        case .requiresApproval: return (true, approvalMessage)
        default: return (false, message == approvalMessage ? nil : message)
        }
    }

    /// Returns an error message, or nil on success.
    static func set(_ on: Bool) -> String? {
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
            if on && needsApproval {
                SMAppService.openSystemSettingsLoginItems()
                return approvalMessage
            }
            return nil
        } catch {
            return error.localizedDescription
        }
    }
}

// MARK: - Global hotkey (Carbon; needs no Accessibility permission)

struct HotKeyCombo: Equatable {
    var keyCode: UInt32
    var modifiers: UInt32      // Carbon modifier mask
    var key: String            // printable key label, e.g. "N"

    static let `default` = HotKeyCombo(keyCode: UInt32(kVK_ANSI_N),
                                       modifiers: UInt32(controlKey | optionKey | cmdKey), key: "N")

    var display: String {
        var s = ""
        if modifiers & UInt32(controlKey) != 0 { s += "⌃" }
        if modifiers & UInt32(optionKey) != 0 { s += "⌥" }
        if modifiers & UInt32(shiftKey) != 0 { s += "⇧" }
        if modifiers & UInt32(cmdKey) != 0 { s += "⌘" }
        return s + key
    }

    /// Builds a combo from a key press; nil unless ⌘, ⌃ or ⌥ is held.
    init?(event: NSEvent) {
        let f = event.modifierFlags
        var m: UInt32 = 0
        if f.contains(.command) { m |= UInt32(cmdKey) }
        if f.contains(.option) { m |= UInt32(optionKey) }
        if f.contains(.control) { m |= UInt32(controlKey) }
        if f.contains(.shift) { m |= UInt32(shiftKey) }
        guard m & UInt32(cmdKey | optionKey | controlKey) != 0 else { return nil }
        keyCode = UInt32(event.keyCode)
        modifiers = m
        key = Self.label(for: event)
    }

    init(keyCode: UInt32, modifiers: UInt32, key: String) {
        self.keyCode = keyCode; self.modifiers = modifiers; self.key = key
    }

    private static func label(for event: NSEvent) -> String {
        label(keyCode: Int(event.keyCode), characters: event.charactersIgnoringModifiers)
    }

    /// AppKit answers with private-use characters for keys that type nothing; those have no glyph.
    static func label(keyCode: Int, characters: String?) -> String {
        let named: [Int: String] = [kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫",
                                    kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
                                    kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5",
                                    kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10",
                                    kVK_F11: "F11", kVK_F12: "F12", kVK_F13: "F13", kVK_F14: "F14", kVK_F15: "F15",
                                    kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18", kVK_F19: "F19", kVK_F20: "F20",
                                    kVK_ForwardDelete: "⌦", kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
                                    kVK_Escape: "⎋", kVK_ANSI_KeypadEnter: "⌅", kVK_ANSI_KeypadClear: "⌧", kVK_Help: "Help"]
        if let n = named[keyCode] { return n }
        let c = characters?.uppercased() ?? ""
        return c.isEmpty || c.unicodeScalars.contains(where: { $0.value < 32 || (0xE000...0xF8FF).contains($0.value) }) ? "#\(keyCode)" : c
    }

    // Persistence (the noise-mode combo keeps its 1.0 keys)
    static func load(for action: HotKeyAction) -> HotKeyCombo? {
        let d = UserDefaults.standard
        let p = action.defaultsPrefix
        if d.bool(forKey: p + "Cleared") { return nil }
        guard d.object(forKey: p + "Code") != nil else { return action == .cycleMode ? .default : nil }
        return HotKeyCombo(keyCode: UInt32(d.integer(forKey: p + "Code")),
                           modifiers: UInt32(d.integer(forKey: p + "Mods")),
                           key: label(keyCode: d.integer(forKey: p + "Code"), characters: d.string(forKey: p + "Key") ?? "?"))
    }

    static func save(_ combo: HotKeyCombo?, for action: HotKeyAction) {
        let d = UserDefaults.standard
        let p = action.defaultsPrefix
        if let combo {
            d.set(Int(combo.keyCode), forKey: p + "Code")
            d.set(Int(combo.modifiers), forKey: p + "Mods")
            d.set(combo.key, forKey: p + "Key")
            d.removeObject(forKey: p + "Cleared")
        } else {
            d.removeObject(forKey: p + "Code")
            d.set(true, forKey: p + "Cleared")
        }
    }
}

/// Why a recorded combination is refused. Checked before a new combination is saved, so the
/// noise-mode shortcut can never take over a macOS or everyday app shortcut.
enum HotKeyConflict: Equatable {
    case system(String)             // a macOS shortcut (built-in list or enabled in System Settings)
    case tooSimple                  // ⌘C-style app shortcuts, ⌥ letters that type characters
    case otherAction(HotKeyAction)  // already used by another action of this app

    var message: String {
        switch self {
        case .system(let name): return String(format: L("Bu kısayol macOS'ta kullanılıyor: %@"), name)
        case .tooSimple: return L("Uygulama kısayollarıyla çakışmaması için en az iki değiştirici tuş kullanın (⌃⌥⌘ içinden) ya da bir F tuşu seçin.")
        case .otherAction(let a): return String(format: L("Bu kısayol zaten şu işlem için kullanılıyor: %@"), a.title)
        }
    }

    static let relevantModifiers = UInt32(cmdKey | optionKey | controlKey | shiftKey)

    /// macOS default shortcuts, names as localization keys (they stay reserved even if switched off, the user may turn them back on).
    static let systemDefaults: [(code: Int, mods: Int, name: String)] = [
        (kVK_Space, cmdKey, "Spotlight"),
        (kVK_Space, cmdKey | optionKey, "Finder araması"),
        (kVK_Space, controlKey, "Giriş kaynağı"),
        (kVK_Space, controlKey | optionKey, "Giriş kaynağı"),
        (kVK_Space, controlKey | cmdKey, "Emoji ve Semboller"),
        (kVK_Tab, cmdKey, "Uygulama değiştirici"),
        (kVK_Tab, cmdKey | shiftKey, "Uygulama değiştirici"),
        (kVK_ANSI_Grave, cmdKey, "Pencere değiştirici"),
        (kVK_ANSI_3, cmdKey | shiftKey, "Ekran görüntüsü"),
        (kVK_ANSI_4, cmdKey | shiftKey, "Ekran görüntüsü"),
        (kVK_ANSI_5, cmdKey | shiftKey, "Ekran görüntüsü"),
        (kVK_ANSI_6, cmdKey | shiftKey, "Ekran görüntüsü"),
        (kVK_ANSI_3, cmdKey | shiftKey | controlKey, "Ekran görüntüsü"),
        (kVK_ANSI_4, cmdKey | shiftKey | controlKey, "Ekran görüntüsü"),
        (kVK_ANSI_Q, cmdKey | controlKey, "Ekranı Kilitle"),
        (kVK_ANSI_F, cmdKey | controlKey, "Tam Ekran"),
        (kVK_ANSI_D, cmdKey | optionKey, "Dock"),
        (kVK_ANSI_H, cmdKey | optionKey, "Diğerlerini Gizle"),
        (kVK_Escape, cmdKey | optionKey, "Çıkmaya Zorla"),
        (kVK_ANSI_Slash, cmdKey | shiftKey, "Yardım"),
        (kVK_ANSI_8, cmdKey | optionKey, "Büyütme"),
        (kVK_ANSI_Equal, cmdKey | optionKey, "Büyütme"),
        (kVK_ANSI_Minus, cmdKey | optionKey, "Büyütme"),
        (kVK_ANSI_8, cmdKey | optionKey | controlKey, "Renkleri Ters Çevir"),
        (kVK_F5, cmdKey, "VoiceOver"),
        (kVK_F5, cmdKey | optionKey, "Erişilebilirlik Kestirmeleri"),
        (kVK_UpArrow, controlKey, "Mission Control"),
        (kVK_DownArrow, controlKey, "App Exposé"),
        (kVK_LeftArrow, controlKey, "Spaces"),
        (kVK_RightArrow, controlKey, "Spaces"),
    ]

    /// Shortcuts switched on in System Settings → Keyboard → Keyboard Shortcuts.
    static func enabledSymbolicHotKeys() -> [HotKeyCombo] {
        var ref: Unmanaged<CFArray>?
        guard CopySymbolicHotKeys(&ref) == noErr, let list = ref?.takeRetainedValue() as? [[String: Any]] else { return [] }
        return list.compactMap { entry in
            guard (entry[kHISymbolicHotKeyEnabled as String] as? Bool) == true,
                  let code = entry[kHISymbolicHotKeyCode as String] as? Int,
                  let mods = entry[kHISymbolicHotKeyModifiers as String] as? Int else { return nil }
            return HotKeyCombo(keyCode: UInt32(code), modifiers: UInt32(mods), key: "")
        }
    }

    static func isFunctionKey(_ code: UInt32) -> Bool {
        [kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
         kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19].contains(Int(code))
    }

    /// nil when `combo` is safe to register for `action`.
    static func check(_ combo: HotKeyCombo, for action: HotKeyAction,
                      existing: [HotKeyAction: HotKeyCombo], enabledSystem: [HotKeyCombo]) -> HotKeyConflict? {
        let mods = combo.modifiers & relevantModifiers
        let same = { (code: UInt32, m: UInt32) in code == combo.keyCode && (m & relevantModifiers) == mods }
        if let hit = systemDefaults.first(where: { same(UInt32($0.code), UInt32($0.mods)) }) { return .system(L(hit.name)) }
        if enabledSystem.contains(where: { same($0.keyCode, $0.modifiers) }) { return .system(L("Sistem Ayarları kısayolu")) }
        let held = [cmdKey, optionKey, controlKey].filter { mods & UInt32($0) != 0 }.count
        if held < 2 && !isFunctionKey(combo.keyCode) { return .tooSimple }
        if let other = existing.first(where: { $0.key != action && same($0.value.keyCode, $0.value.modifiers) }) {
            return .otherAction(other.key)
        }
        return nil
    }
}

/// Which modes the noise-mode shortcut steps through (same choices as the headphones' own button).
enum HotKeyCycle: String, CaseIterable, Identifiable {
    case all, ncAmbient, ncOff, ambientOff
    var id: String { rawValue }
    var modes: [ListeningMode] {
        switch self {
        case .all: return [.noiseCancelling, .ambient, .off]
        case .ncAmbient: return [.noiseCancelling, .ambient]
        case .ncOff: return [.noiseCancelling, .off]
        case .ambientOff: return [.ambient, .off]
        }
    }
    var title: String {
        switch self {
        case .all: return L("Gürültü Engelleme → Ortam Sesi → Kapalı")
        case .ncAmbient: return L("Gürültü Engelleme ↔ Ortam Sesi")
        case .ncOff: return L("Gürültü Engelleme ↔ Kapalı")
        case .ambientOff: return L("Ortam Sesi ↔ Kapalı")
        }
    }
    /// The mode after `current`; a mode outside the cycle starts it from the beginning.
    func next(after current: ListeningMode?) -> ListeningMode {
        guard let current, let i = modes.firstIndex(of: current) else { return modes[0] }
        return modes[(i + 1) % modes.count]
    }
}

/// Actions that can have a global keyboard shortcut.
enum HotKeyAction: Int, CaseIterable, Identifiable {
    case cycleMode = 1, nextEq, toggleSpeakToChat, playOnMac, nextProfile, toggleDsee
    var id: Int { rawValue }
    var title: String {
        switch self {
        case .cycleMode: return L("Gürültü modunu değiştir")
        case .nextEq: return L("Sonraki ekolayzer ön ayarı")
        case .toggleSpeakToChat: return L("Konuşarak Sohbet aç / kapat")
        case .playOnMac: return L("Sesi Mac'e al")
        case .nextProfile: return L("Sonraki profil")
        case .toggleDsee: return L("DSEE Extreme aç / kapat")
        }
    }
    var defaultsPrefix: String { self == .cycleMode ? "hotkey" : "hotkey.\(rawValue)." }
}

/// Registers several Carbon hotkeys; needs no Accessibility permission.
final class GlobalHotKey {
    private var refs: [Int: EventHotKeyRef] = [:]
    private var handler: EventHandlerRef?
    nonisolated(unsafe) private static var action: ((Int) -> Void)?

    init() {}

    private func installHandler() {
        guard handler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
            var hk = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                              nil, MemoryLayout<EventHotKeyID>.size, nil, &hk)
            let id = Int(hk.id)
            DispatchQueue.main.async { GlobalHotKey.action?(id) }
            return noErr
        }, 1, &spec, nil, &handler)
    }

    func setHandler(_ action: @escaping (Int) -> Void) { Self.action = action }

    @discardableResult
    func register(_ combo: HotKeyCombo, id: Int) -> OSStatus {
        installHandler()
        unregister(id: id)
        var ref: EventHotKeyRef?
        let hkid = EventHotKeyID(signature: OSType(0x584D3543), id: UInt32(id)) // 'XM5C'
        let st = RegisterEventHotKey(combo.keyCode, combo.modifiers, hkid, GetApplicationEventTarget(), 0, &ref)
        if st == noErr, let ref { refs[id] = ref }
        return st
    }

    func unregister(id: Int) {
        if let ref = refs.removeValue(forKey: id) { UnregisterEventHotKey(ref) }
    }

    func unregisterAll() {
        for id in Array(refs.keys) { unregister(id: id) }
    }
}

// MARK: - Notifications

enum Notifier {
    static func requestPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    static func post(_ title: String, _ body: String, id: String, sound: Bool = true,
                     completion: (@Sendable (Error?) -> Void)? = nil) {
        let c = UNMutableNotificationContent()
        c.title = title
        c.body = body
        if sound { c.sound = .default }
        let req = UNNotificationRequest(identifier: id, content: c, trigger: nil)
        UNUserNotificationCenter.current().add(req) { completion?($0) }
    }
}

// MARK: - Multipoint

struct PairedDevice: Identifiable, Equatable {
    var id: String { mac }
    let mac: String          // "AA:BB:CC:DD:EE:FF"
    let name: String
    let connected: Bool
    let playing: Bool
}

// MARK: - System output volume (CoreAudio; works inside the App Sandbox)

import CoreAudio
import AudioToolbox

enum SystemVolume {
    private static func volumeAddress() -> AudioObjectPropertyAddress {
        AudioObjectPropertyAddress(mSelector: kAudioHardwareServiceDeviceProperty_VirtualMainVolume,
                                   mScope: kAudioDevicePropertyScopeOutput,
                                   mElement: kAudioObjectPropertyElementMain)
    }

    /// 0…1, or nil when the output device has no adjustable volume.
    static func get(device: AudioObjectID? = nil) -> Float? {
        guard let dev = device ?? AudioDevices.defaultDevice(input: false) else { return nil }
        var addr = volumeAddress()
        guard AudioObjectHasProperty(dev, &addr) else { return nil }
        var vol = Float32(0)
        var size = UInt32(MemoryLayout<Float32>.size)
        return AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &vol) == noErr ? vol : nil
    }

    @discardableResult
    static func set(_ value: Float, device: AudioObjectID? = nil) -> Bool {
        guard let dev = device ?? AudioDevices.defaultDevice(input: false) else { return false }
        var addr = volumeAddress()
        guard AudioObjectHasProperty(dev, &addr) else { return false }
        var vol = Float32(min(1, max(0, value)))
        return AudioObjectSetPropertyData(dev, &addr, 0, nil, UInt32(MemoryLayout<Float32>.size), &vol) == noErr
    }

    static func setOnDefaultOutput(_ value: Float) -> AudioObjectID? {
        guard let output = AudioDevices.defaultDevice(input: false), set(value, device: output) else { return nil }
        return output
    }

    /// `change` runs when macOS or the user moves the sound to another output.
    static func observeOutput(change: @escaping @MainActor () -> Void) -> (() -> Void)? {
        func address() -> AudioObjectPropertyAddress {
            AudioObjectPropertyAddress(mSelector: kAudioHardwarePropertyDefaultOutputDevice,
                                       mScope: kAudioObjectPropertyScopeGlobal, mElement: kAudioObjectPropertyElementMain)
        }
        let system = AudioObjectID(kAudioObjectSystemObject)
        var a = address()
        let listener: AudioObjectPropertyListenerBlock = { _, _ in MainActor.assumeIsolated { change() } }
        guard AudioObjectAddPropertyListenerBlock(system, &a, .main, listener) == noErr else { return nil }
        return {
            var a = address()
            AudioObjectRemovePropertyListenerBlock(system, &a, .main, listener)
        }
    }

    static func observe(device: AudioObjectID, change: @escaping @MainActor () -> Void) -> (() -> Void)? {
        var address = volumeAddress()
        let listener: AudioObjectPropertyListenerBlock = { _, _ in MainActor.assumeIsolated { change() } }
        guard AudioObjectAddPropertyListenerBlock(device, &address, .main, listener) == noErr else { return nil }
        return {
            var address = volumeAddress()
            AudioObjectRemovePropertyListenerBlock(device, &address, .main, listener)
        }
    }
}

// MARK: - Small helpers

extension Array where Element == UInt8 {
    var hex: String { map { String(format: "%02x", $0) }.joined(separator: " ") }
}

/// Turkish source string → localized (en.lproj provides English).
func L(_ key: String) -> String { NSLocalizedString(key, comment: "") }

/// "%72" in Turkish, "72%" in English.
func percentText(_ n: Int) -> String { String(format: L("%%%d"), n) }
