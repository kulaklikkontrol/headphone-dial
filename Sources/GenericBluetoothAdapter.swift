import CoreAudio
import Foundation
@preconcurrency import IOBluetooth

/// Any paired Bluetooth headphones, using only what macOS offers (IOBluetooth + CoreAudio):
/// connect / disconnect, bring playback back to the Mac, follow Mac playback automatically and
/// show the battery level when macOS reports it. No vendor protocol, so no ANC/EQ/etc.
@MainActor
final class GenericBluetoothAdapter: HeadphoneAdapter {
    static let kind = AdapterKind.generic

    static func matchScore(_ id: DeviceIdentity) -> Int { id.isAudio ? 10 : 0 }

    let identity: DeviceIdentity
    var capabilities: HeadphoneCapabilities { .basic }

    private let device: BluetoothDeviceHandle
    private weak var host: AdapterHost?
    private let routing: AudioRouting
    private let batterySource: BatterySource
    /// Runs `body` after `delay` seconds (tests run it by hand).
    private let schedule: (TimeInterval, @escaping @MainActor () -> Void) -> Void
    private let now: () -> Date

    /// Polls while macOS brings the connection / audio device up.
    static let pollInterval: TimeInterval = 0.5
    static let connectTimeout: TimeInterval = 15
    static let routeTimeout: TimeInterval = 8
    /// Quiet pages (Mac handoff) give up sooner: the headphones may be off or held by another Mac.
    static let quietConnectTimeout: TimeInterval = 12
    /// Auto switch at most this often (a burst of system sounds must not bounce the headphones).
    static let autoSwitchCooldown: TimeInterval = 15
    /// `system_profiler` is slow; battery is refreshed at most this often.
    static let batteryInterval: TimeInterval = 120

    private var generation = 0          // cancels outstanding polls on disconnect / reconnect
    private var lastAutoSwitch = Date.distantPast
    private var lastBatteryRead = Date.distantPast
    /// macOS has reported a level since these headphones connected.
    private var hasBattery = false
    private(set) var connected = false
    /// Learned from this device's past connections (Settings: per device), nil: `connectTimeout`.
    var connectTimeoutOverride: TimeInterval?
    private var effectiveConnectTimeout: TimeInterval { connectTimeoutOverride ?? Self.connectTimeout }

    init(device: BluetoothDeviceHandle, identity: DeviceIdentity, host: AdapterHost,
         routing: AudioRouting = CoreAudioRouting(), battery: BatterySource = SystemProfilerBattery(),
         schedule: @escaping (TimeInterval, @escaping @MainActor () -> Void) -> Void = GenericBluetoothAdapter.mainQueue,
         now: @escaping () -> Date = Date.init) {
        self.device = device
        self.identity = identity
        self.host = host
        self.routing = routing
        self.batterySource = battery
        self.schedule = schedule
        self.now = now
    }

    nonisolated static func mainQueue(_ delay: TimeInterval, _ body: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { MainActor.assumeIsolated { body() } }
    }

    // MARK: Connection

    func connect() {
        // macOS also reports the connection that "Play on Mac" just opened: the wait for its audio device
        // goes on (no new generation), otherwise the sound would stay on the old output.
        if device.isConnectedNow {
            didConnect()
            return
        }
        generation += 1
        connected = false
        host?.adapter(self, didChange: .connecting)
        host?.adapterLog(String(format: L("→ %@ bağlanılıyor (macOS Bluetooth)"), device.displayName))
        guard page() else { return }
        waitForConnection(generation, deadline: now().addingTimeInterval(effectiveConnectTimeout)) { [weak self] in
            guard let self, !self.connected else { return }
            self.didConnect()
        }
    }

    /// Experimental Mac handoff: pages the headphones without the "Connecting…" screen, and stays
    /// silent when they do not answer (they may be off, or in use by another Mac).
    func connectQuietly() {
        guard !connected else { return }
        generation += 1
        if device.isConnectedNow {
            didConnect()
            return
        }
        guard device.openInBackground(failed: {}) else { return }
        waitForConnection(generation, deadline: now().addingTimeInterval(max(Self.quietConnectTimeout, connectTimeoutOverride ?? 0)), onTimeout: {}) { [weak self] in
            guard let self else { return }
            self.host?.adapterLog(String(format: L("Mac'ler arası geçiş: %@ bu Mac'e bağlandı"), self.device.displayName))
            self.didConnect()
        }
    }

    func disconnect() {
        generation += 1
        connected = false
        device.close()
        host?.adapterLog(String(format: L("Bağlantı kesildi: %@"), device.displayName))
        host?.adapter(self, didChange: .disconnected(L("Bağlantı kesildi.")))
    }

    /// Another adapter took over: stop polling, leave the device as it is.
    func deactivate() {
        generation += 1
        connected = false
    }

    /// The headphones dropped the connection (or the user connected them to another device).
    func connectionLost() {
        guard connected else { return }
        connected = false
        host?.adapter(self, didChange: .disconnected(L("Bağlı değil. Kulaklığı açın; uygulama kendiliğinden bağlanır.")))
    }

    /// Starts the page of the attempt under way. The interface does not wait for it: the attempt ends when
    /// the headphones are connected, macOS gives up on them, or the connect timeout runs out.
    private func page() -> Bool {
        let gen = generation
        let started = device.openInBackground { [weak self] in
            guard let self, gen == self.generation, !self.connected, !self.device.isConnectedNow else { return }
            self.fail(L("Kulaklığa bağlanılamadı. Açık ve yakında olduğundan emin olun."))
        }
        if !started { fail(L("Kulaklığa bağlanılamadı. Açık ve yakında olduğundan emin olun.")) }
        return started
    }

    private func didConnect() {
        if !connected { hasBattery = false }
        connected = true
        host?.adapter(self, didChange: .connected)
        refreshStatus(force: true)
    }

    private func fail(_ message: String) {
        generation += 1
        connected = false
        host?.adapterLog("⚠︎ \(device.displayName): \(message)")
        host?.adapter(self, didChange: .disconnected(message))
    }

    private func waitForConnection(_ gen: Int, deadline: Date, onTimeout: (@MainActor () -> Void)? = nil,
                                   then: @escaping @MainActor () -> Void) {
        guard gen == generation else { return }
        if device.isConnectedNow { then(); return }
        guard now() < deadline else {
            if let onTimeout { onTimeout() } else { fail(L("Kulaklığa bağlanılamadı. Açık ve yakında olduğundan emin olun.")) }
            return
        }
        schedule(Self.pollInterval) { [weak self] in
            self?.waitForConnection(gen, deadline: deadline, onTimeout: onTimeout, then: then)
        }
    }

    // MARK: Playback

    func pullToMac() {
        generation += 1
        let gen = generation
        let route = { [weak self] in
            guard let self else { return }
            if !self.connected { self.didConnect() }
            self.routeOutput(gen, deadline: self.now().addingTimeInterval(Self.routeTimeout))
        }
        if device.isConnectedNow { route(); return }
        connected = false
        host?.adapter(self, didChange: .connecting)
        host?.adapterLog(String(format: L("→ %@ Mac'e alınıyor"), device.displayName))
        guard page() else { return }
        waitForConnection(gen, deadline: now().addingTimeInterval(effectiveConnectTimeout), then: route)
    }

    func playbackStartedOnMac(started: () -> Void) {
        guard !device.isConnectedNow, now().timeIntervalSince(lastAutoSwitch) > Self.autoSwitchCooldown else { return }
        lastAutoSwitch = now()
        started()
        host?.adapterLog(String(format: L("Mac'te ses başladı → %@ Mac'e alınıyor"), device.displayName))
        pullToMac()
    }

    /// Makes the headphones the Mac's output once CoreAudio has published them.
    private func routeOutput(_ gen: Int, deadline: Date) {
        guard gen == generation else { return }
        if let out = routing.outputDevice(name: device.displayName, address: device.address) {
            if routing.defaultOutput() != out {
                let ok = routing.setDefaultOutput(out)
                host?.adapterLog(ok ? String(format: L("Ses çıkışı: %@"), device.displayName) : L("⚠︎ Ses çıkışı değiştirilemedi"))
            }
            return
        }
        guard now() < deadline else {
            host?.adapterLog(String(format: L("⚠︎ %@ ses aygıtı olarak görünmedi"), device.displayName))
            return
        }
        schedule(Self.pollInterval) { [weak self] in self?.routeOutput(gen, deadline: deadline) }
    }

    /// True when the Mac's current output is these headphones.
    var isMacOutput: Bool {
        guard let out = routing.outputDevice(name: device.displayName, address: device.address) else { return false }
        return routing.defaultOutput() == out
    }

    // MARK: Status

    func refreshStatus() { refreshStatus(force: false) }

    private func refreshStatus(force: Bool) {
        guard connected, force || now().timeIntervalSince(lastBatteryRead) >= Self.batteryInterval else { return }
        lastBatteryRead = now()
        let address = device.address
        batterySource.read(address: address) { [weak self] levels in
            guard let self, self.connected else { return }
            // One failed read is no news: the last level stays until macOS reports again or the headphones leave.
            if levels == nil, self.hasBattery { return }
            self.hasBattery = levels != nil
            self.host?.adapter(self, didUpdateBattery: levels ?? BatteryLevels())
        }
    }
}

// MARK: - Battery

struct BatteryLevels: Equatable {
    var main: Int?
    var left: Int?
    var right: Int?
    var caseLevel: Int?

    var isEmpty: Bool { main == nil && left == nil && right == nil && caseLevel == nil }
    /// One number for the menu bar: the headset, or the emptier earbud.
    var overall: Int? { main ?? [left, right].compactMap { $0 }.min() }
}

@MainActor
protocol BatterySource {
    /// Calls back on the main actor; nil when macOS does not report a level for the device.
    func read(address: String, completion: @escaping @MainActor (BatteryLevels?) -> Void)
}

/// Battery levels macOS shows in its Bluetooth menu, read from `system_profiler SPBluetoothDataType -json`.
/// Many headphones do not report one at all; then the UI simply shows none.
struct SystemProfilerBattery: BatterySource {
    nonisolated init() {}

    func read(address: String, completion: @escaping @MainActor (BatteryLevels?) -> Void) {
        DispatchQueue.global(qos: .utility).async {
            let levels = Self.runSystemProfiler().flatMap { Self.parse($0, address: address) }
            DispatchQueue.main.async { MainActor.assumeIsolated { completion(levels) } }
        }
    }

    nonisolated private static func runSystemProfiler() -> Data? {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        p.arguments = ["SPBluetoothDataType", "-json", "-detailLevel", "basic"]
        let pipe = Pipe()
        p.standardOutput = pipe
        p.standardError = FileHandle.nullDevice
        do { try p.run() } catch { return nil }
        let timeout = DispatchWorkItem { if p.isRunning { p.terminate() } }
        DispatchQueue.global().asyncAfter(deadline: .now() + 10, execute: timeout)
        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        p.waitUntilExit()
        timeout.cancel()
        return p.terminationStatus == 0 ? data : nil
    }

    /// Finds the device by address in the report and reads its `device_batteryLevel*` values ("85%").
    nonisolated static func parse(_ json: Data, address: String) -> BatteryLevels? {
        guard let root = try? JSONSerialization.jsonObject(with: json) as? [String: Any],
              let controllers = root["SPBluetoothDataType"] as? [[String: Any]] else { return nil }
        let wanted = DeviceIdentity.normalizedAddress(address)
        for controller in controllers {
            for (_, list) in controller {
                guard let entries = list as? [[String: Any]] else { continue }
                for entry in entries {
                    for (_, value) in entry {
                        guard let info = value as? [String: Any],
                              let addr = info["device_address"] as? String,
                              DeviceIdentity.normalizedAddress(addr) == wanted else { continue }
                        var b = BatteryLevels()
                        b.main = percent(info["device_batteryLevelMain"]) ?? percent(info["device_batteryLevel"])
                        b.left = percent(info["device_batteryLevelLeft"])
                        b.right = percent(info["device_batteryLevelRight"])
                        b.caseLevel = percent(info["device_batteryLevelCase"])
                        return b.isEmpty ? nil : b
                    }
                }
            }
        }
        return nil
    }

    nonisolated static func percent(_ v: Any?) -> Int? {
        let n: Int?
        switch v {
        case let s as String: n = Int(s.trimmingCharacters(in: CharacterSet(charactersIn: "% ")))
        case let i as Int: n = i
        default: n = nil
        }
        return n.flatMap { (0...100).contains($0) ? $0 : nil }
    }
}

// MARK: - Audio routing seam

@MainActor
protocol AudioRouting {
    /// The CoreAudio output device of the headphones, once macOS has created it.
    func outputDevice(name: String, address: String) -> AudioObjectID?
    func defaultOutput() -> AudioObjectID?
    @discardableResult func setDefaultOutput(_ device: AudioObjectID) -> Bool
}

struct CoreAudioRouting: AudioRouting {
    nonisolated init() {}

    func outputDevice(name: String, address: String) -> AudioObjectID? {
        // Bluetooth device UIDs contain the address ("11-22-33-AA-BB-CC:output"); fall back to the name.
        let dashed = address.replacingOccurrences(of: ":", with: "-")
        let outputs = AudioDevices.all().filter { AudioDevices.hasOutput($0) }
        if !address.isEmpty, let d = outputs.first(where: { AudioDevices.uid($0)?.localizedCaseInsensitiveContains(dashed) == true }) {
            return d
        }
        return outputs.first { AudioDevices.name($0) == name && AudioDevices.isBluetooth($0) }
    }

    func defaultOutput() -> AudioObjectID? { AudioDevices.defaultDevice(input: false) }

    func setDefaultOutput(_ device: AudioObjectID) -> Bool { AudioDevices.setDefault(device, input: false) }
}
