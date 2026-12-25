// What the app does per brand and per pair of headphones while they are connected: the learned
// connect time, the remembered volume, the Mac microphone, the brand welcome.
import CoreAudio
import Foundation

extension HeadphoneController {
    /// Bluetooth address of the current headphones ("" in the demo).
    var currentAddress: String { isDemo ? "" : activeAdapter?.identity.address ?? "" }
    var currentDeviceSettings: DeviceSettings { DeviceSettingsStore.shared[currentAddress] }

    /// The nickname, else the Bluetooth name. `deviceName` stays the macOS name (audio routing matches it).
    var shownDeviceName: String {
        DeviceSettingsStore.shared.displayName(address: currentAddress, fallback: deviceName)
    }

    /// Auto pull for these headphones: their own choice, the brand's default (Apple/Beats off), the global switch.
    var effectiveAutoPull: Bool {
        DeviceSettingsStore.shared.effectiveAutoPull(address: currentAddress, brand: brandMatch,
                                                     global: ProfileStore.shared.autoPullAudio)
    }

    func updateDeviceSettings(_ body: (inout DeviceSettings) -> Void) {
        let address = currentAddress
        guard !address.isEmpty else { return }
        objectWillChange.send()
        DeviceSettingsStore.shared.update(address, body)
        if !currentDeviceSettings.rememberVolume { cancelVolumeRestore() }
        if adapterKind.usesMacLayer { genericAdapter?.connectTimeoutOverride = currentDeviceSettings.learnedConnectTimeout }
    }

    /// Drops everything stored for these headphones (nickname, learned times, volume, welcome).
    func forgetDeviceSettings() {
        let address = currentAddress
        guard !address.isEmpty else { return }
        objectWillChange.send()
        cancelVolumeRestore()
        if welcomeAddress == address { welcomeAddress = nil; welcomeMatch = nil }
        DeviceSettingsStore.shared.forget(address)
        chooseModel(nil)
        if adapterKind.usesMacLayer { genericAdapter?.connectTimeoutOverride = nil }
    }

    func markWelcomed() {
        if let address = welcomeAddress { DeviceSettingsStore.shared.update(address) { $0.welcomed = true } }
        welcomeAddress = nil
        welcomeMatch = nil
    }

    func brandStateChanged(from old: ConnectionState) {
        cancelVolumeRestore()
        if state != .connected {
            welcomeAddress = nil
            welcomeMatch = nil
        }
        switch state {
        case .connecting: connectStartedAt = Date()
        case .connected:
            if !isDemo { ReviewPrompt.shared.successfulUse() }
            brandConnected()
        case .disconnected:
            if !isDemo, old == .connected || old == .connecting { ReviewPrompt.shared.problemOccurred() }
            connectStartedAt = nil
        default: connectStartedAt = nil
        }
    }

    private func brandConnected() {
        let started = connectStartedAt
        connectStartedAt = nil
        let address = currentAddress
        guard !address.isEmpty else { return }
        let store = DeviceSettingsStore.shared
        let match = brandMatch, name = deviceName, measured = adapterKind.usesMacLayer
        store.update(address) { s in
            if measured, let started { s.recordConnect(seconds: Date().timeIntervalSince(started)) }
            s.brandID = match?.brand.id
            s.modelID = match?.model?.id
            s.name = name
        }
        let settings = store[address]
        if measured { genericAdapter?.connectTimeoutOverride = settings.learnedConnectTimeout }
        identifyFromDeviceInfo()
        showBrandWelcome(for: brandMatch)
        restoreVolume(address: address)
    }

    func showBrandWelcome(for match: BrandMatch?) {
        let address = currentAddress
        guard state == .connected, !address.isEmpty, let match,
              !DeviceSettingsStore.shared[address].welcomed else { return }
        if welcomeAddress == address && welcomeMatch == match { return }
        welcomeAddress = address
        welcomeMatch = match
    }

    /// Puts the saved volume back when macOS moves the output to a verified endpoint. Observe both
    /// the current output and the target so a volume change before routing cancels the restore.
    private func restoreVolume(address: String) {
        guard outputVolume?.history.mayRestore(on: AudioDevices.verifiedBluetoothOutput(address: address), now: Date()) ?? true else {
            keepPresentVolume()
            return
        }
        volumeRestoreUntil = Date().addingTimeInterval(4)
        let settings = DeviceSettingsStore.shared[address]
        guard settings.rememberVolume, settings.volume != nil else { return }
        let observation = VolumeRestore.Observation()
        observation.watch(AudioDevices.defaultDevice(input: false))
        observation.watch(AudioDevices.verifiedBluetoothOutput(address: address))
        pendingVolumeRestore = observation
        func attempt(_ n: Int) {
            DispatchQueue.main.asyncAfter(deadline: .now() + VolumeRestore.interval) { [weak self] in
                guard let self, self.pendingVolumeRestore === observation else { return }
                let output = AudioDevices.defaultDevice(input: false)
                let target = AudioDevices.verifiedBluetoothOutput(address: address)
                let settings = DeviceSettingsStore.shared[address]
                let routed = output != nil && output == target
                // The monitor saw the sound arrive: it tells macOS's own first volume from a change by the user,
                // also when the output came and moved between two tries.
                let arrival = routed ? self.outputVolume?.history : nil
                let changed = VolumeRestore.changedByUser(target: target, arrival: arrival, now: Date(),
                                                          observed: observation.hasChanged(except:))
                switch VolumeRestore.step(attempt: n, connected: self.state == .connected && self.currentAddress == address,
                                          isOutput: routed, remembered: settings.rememberVolume ? settings.volume : nil,
                                          volumeChanged: changed,
                                          watchedOutput: arrival != nil || target.map(observation.isWatching) ?? false) {
                case .wait:
                    observation.watch(output)
                    observation.watch(target)
                    attempt(n + 1)
                case .stop:
                    self.cancelVolumeRestore()
                    if changed, self.state == .connected { self.keepPresentVolume() }
                case .apply(let v):
                    self.cancelVolumeRestore()
                    guard let target, AudioDevices.defaultDevice(input: false) == target,
                          AudioDevices.isBluetoothEndpoint(target, of: address),
                          SystemVolume.set(Float(v / 100), device: target) else { return }
                    self.volumeRestoreUntil = Date().addingTimeInterval(1)
                    self.systemVolume = v
                    self.log(String(format: L("Ses düzeyi bu kulaklık için hatırlanan değere alındı: %%%d"), Int(v)))
                }
            }
        }
        attempt(0)
    }

    /// The volume in use wins over the remembered one, and is remembered from now on.
    private func keepPresentVolume() {
        volumeRestoreUntil = .distantPast
        readSystemVolume()
    }

    func cancelVolumeRestore() {
        pendingVolumeRestore?.stop()
        pendingVolumeRestore = nil
    }

    /// Remembers the Mac volume for these headphones (not in the first seconds, before it is restored).
    func rememberVolume(_ v: Double, output: AudioObjectID, changed: Bool) {
        // Not while a restore waits: the volume macOS gives the new output would overwrite the stored one.
        guard state == .connected, !isDemo, pendingVolumeRestore == nil, Date() > volumeRestoreUntil,
              AudioDevices.defaultDevice(input: false) == output,
              AudioDevices.isBluetoothEndpoint(output, of: currentAddress) else { return }
        DeviceSettingsStore.shared.rememberVolume(v, for: currentAddress, changed: changed)
    }

    /// "Use the Mac's microphone": an app opened the headphones' microphone, macOS switched them to the
    /// call profile. Put the Mac's microphone back (polled by ProfileStore every 2 s).
    func keepMacMicrophoneIfAsked() {
        guard state == .connected, !isDemo, currentDeviceSettings.useMacMicrophone else { return }
        if AudioDevices.keepMacMicrophone(address: currentAddress) {
            log(L("Mikrofon Mac'in kendi mikrofonuna alındı (kulaklık yüksek kaliteli ses profilinde kalır)"))
        }
    }
}

// MARK: - Brand demo (screenshots, trying the brand screens without the headphones)

/// Headphones that connect and disconnect like real ones but never talk to Bluetooth.
@MainActor
final class DemoBluetoothDevice: BluetoothDeviceHandle {
    /// Long enough to see "Connecting…", as with real headphones.
    static let connectTime: TimeInterval = 1
    let displayName: String
    private var connectedFrom: Date? = .distantPast         // connected when the demo starts
    init(name: String) { displayName = name }
    var address: String { "" }
    var isConnectedNow: Bool { connectedFrom.map { $0 <= Date() } ?? false }
    func openInBackground(failed: @escaping @MainActor () -> Void) -> Bool {
        if connectedFrom == nil { connectedFrom = Date().addingTimeInterval(Self.connectTime) }
        return true
    }
    func close() -> Bool { connectedFrom = nil; return true }
}

/// The demo never moves the Mac's sound: it only remembers that it would have, and tells the demo.
@MainActor
final class DemoAudioRouting: AudioRouting {
    private static let headphones = AudioObjectID.max       // not a CoreAudio device
    private let moved: () -> Void
    init(moved: @escaping () -> Void) { self.moved = moved }
    func outputDevice(name: String, address: String) -> AudioObjectID? { Self.headphones }
    func defaultOutput() -> AudioObjectID? { nil }          // so that every "Play on Mac" gets its answer
    func setDefaultOutput(_ device: AudioObjectID) -> Bool { moved(); return true }
}

struct DemoBattery: BatterySource {
    var levels: BatteryLevels
    func read(address: String, completion: @escaping @MainActor (BatteryLevels?) -> Void) { completion(levels) }
}

/// The decision of one try of the post-connect volume restore (pure, tested).
enum VolumeRestore {
    static let interval: TimeInterval = 0.5
    static let maxAttempts = 20

    enum Step: Equatable { case wait, stop, apply(Double) }

    static func step(attempt: Int, connected: Bool, isOutput: Bool, remembered: Double?,
                     volumeChanged: Bool, watchedOutput: Bool) -> Step {
        guard connected, !volumeChanged, let v = remembered else { return .stop }
        if isOutput { return watchedOutput ? .apply(v) : .stop }
        return attempt + 1 < maxAttempts ? .wait : .stop
    }

    /// `observed(device)`: did any watched volume change, leaving out that device?
    static func changedByUser(target: AudioObjectID?, arrival: OutputVolumeHistory?, now: Date,
                              observed: (AudioObjectID?) -> Bool) -> Bool {
        guard let arrival else { return observed(nil) }
        return observed(target) || !arrival.mayRestore(on: target, now: now)
    }

    @MainActor
    final class Observation {
        private var initialVolumes: [AudioObjectID: Float] = [:]
        private var stops: [AudioObjectID: () -> Void] = [:]
        private var receivedChange: Set<AudioObjectID> = []

        func watch(_ device: AudioObjectID?) {
            guard let device, initialVolumes[device] == nil, let initial = SystemVolume.get(device: device) else { return }
            initialVolumes[device] = initial
            stops[device] = SystemVolume.observe(device: device) { [weak self] in self?.receivedChange.insert(device) }
        }

        func isWatching(_ device: AudioObjectID) -> Bool { stops[device] != nil }

        func hasChanged(except ignored: AudioObjectID? = nil) -> Bool {
            initialVolumes.contains { device, initial in
                guard device != ignored else { return false }
                return receivedChange.contains(device)
                    || SystemVolume.get(device: device).map { abs($0 - initial) > 0.0001 } ?? false
            }
        }

        func stop() {
            for stop in stops.values { stop() }
            stops.removeAll()
        }
    }
}
