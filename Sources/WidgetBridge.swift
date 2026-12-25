import Combine
import Foundation
import WidgetKit

/// Writes the headphone state into the App Group for widgets / Control Center and reloads them.
@MainActor
final class WidgetBridge {
    static let shared = WidgetBridge()
    private var pending: DispatchWorkItem?
    private var last = WidgetSnapshot()
    private var cancellables: Set<AnyCancellable> = []

    func start() {
        var left = WidgetSnapshot.load()
        last.eqPresets = left.eqPresets
        // After a crash it still says "connected": not true any more, and from here on the lock says "running".
        if left.connected {
            left.connected = false
            left.save()
        }
        AppLock.shared.hold()
        HeadphoneController.shared.objectWillChange
            .merge(with: ProfileStore.shared.objectWillChange)
            .sink { [weak self] _ in self?.setNeedsUpdate() }
            .store(in: &cancellables)
        setNeedsUpdate()
    }

    func setNeedsUpdate() {
        pending?.cancel()
        let work = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.publish() } }
        pending = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }

    /// Called at quit so widgets do not show a stale "connected" state.
    func appWillTerminate() {
        var s = WidgetSnapshot.load()
        s.appRunning = false
        s.connected = false
        s.updated = Date()
        s.save()
        reload()
    }

    private func publish() {
        var s = Self.snapshot(HeadphoneController.shared, ProfileStore.shared, last: last)
        s.lockHeld = AppLock.shared.hold()
        var cmp = s; cmp.updated = last.updated
        guard cmp != last else { return }
        let namesChanged = s.savedProfiles != last.savedProfiles
        s.updated = Date()
        last = s
        s.save()
        reload()
        if namesChanged { HeadphoneShortcuts.updateAppShortcutParameters() }     // reads the snapshot just saved
    }

    static func snapshot(_ hp: HeadphoneController, _ store: ProfileStore, last: WidgetSnapshot) -> WidgetSnapshot {
        var s = WidgetSnapshot()
        s.appRunning = true
        s.connected = hp.state == .connected
        s.deviceName = hp.shownDeviceName
        s.battery = hp.battery
        s.charging = hp.charging
        s.left = hp.batteryLeft
        s.right = hp.batteryRight
        s.caseLevel = hp.batteryCase
        s.earbuds = hp.isEarbuds
        s.capabilities = hp.capabilities
        s.mode = hp.noiseMode?.rawValue
        s.speakToChat = hp.speakToChat
        s.eqPresetTitle = hp.eqPreset?.title
        // Shortcuts looks up the saved choice also while the headphones are away: the last list stays.
        // Neither the demo's list nor the one assumed before the headphones answered replaces it.
        let known = hp.state == .connected && !hp.isDemo && !hp.eqPresets.isEmpty
        s.eqPresets = known || last.eqPresets.isEmpty ? hp.eqPresets.map { PresetSummary(id: Int($0.number), title: $0.title) } : last.eqPresets
        s.savedProfiles = store.profiles.map(\.summary)
        s.profiles = hp.controlLevel == .full ? store.profiles.map(\.summary) : []
        s.activeProfile = store.activeProfileID
        s.hoursLeft = hp.batteryEstimate?.hours
        return s
    }

    private func reload() {
        WidgetCenter.shared.reloadAllTimelines()
        if #available(macOS 26.0, *) { ControlCenter.shared.reloadAllControls() }
    }
}
