import CoreAudio
import Foundation

/// What the user chose for one pair of headphones (by Bluetooth address), with the brand's defaults
/// underneath. Stored in UserDefaults ("deviceSettings"), nothing leaves the Mac.
struct DeviceSettings: Codable, Equatable {
    /// Shown instead of the Bluetooth name ("Spor kulaklığım").
    var nickname: String?
    /// nil: the brand's default (Apple/Beats off), then the global "auto pull" switch.
    var autoPull: Bool?
    /// Seconds macOS took to connect, newest last (at most `maxSamples`).
    var connectSamples: [Double] = []
    /// Mac volume (0–100) last used with these headphones.
    var volume: Double?
    /// Puts the Mac's volume back when they connect.
    var rememberVolume = true
    /// Keeps the Mac's own microphone as input, so macOS does not switch the headphones to the
    /// low-quality call profile (HFP) whenever an app opens the microphone.
    var useMacMicrophone = false
    /// The brand welcome was shown.
    var welcomed = false
    /// Last recognised brand / model (Settings lists devices by brand).
    var brandID: String?
    var modelID: String?
    var name: String?
    /// Several models share the Bluetooth name: the one the user picked.
    var chosenModelID: String?

    static let maxSamples = 5
    static let minTimeout: TimeInterval = 15
    static let maxTimeout: TimeInterval = 30

    init() {}

    /// Tolerates fields added later (older stored values decode with defaults).
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        nickname = try c.decodeIfPresent(String.self, forKey: .nickname)
        autoPull = try c.decodeIfPresent(Bool.self, forKey: .autoPull)
        connectSamples = try c.decodeIfPresent([Double].self, forKey: .connectSamples) ?? []
        volume = try c.decodeIfPresent(Double.self, forKey: .volume)
        rememberVolume = try c.decodeIfPresent(Bool.self, forKey: .rememberVolume) ?? true
        useMacMicrophone = try c.decodeIfPresent(Bool.self, forKey: .useMacMicrophone) ?? false
        welcomed = try c.decodeIfPresent(Bool.self, forKey: .welcomed) ?? false
        brandID = try c.decodeIfPresent(String.self, forKey: .brandID)
        modelID = try c.decodeIfPresent(String.self, forKey: .modelID)
        name = try c.decodeIfPresent(String.self, forKey: .name)
        chosenModelID = try c.decodeIfPresent(String.self, forKey: .chosenModelID)
    }

    mutating func recordConnect(seconds: TimeInterval) {
        guard seconds > 0, seconds < 120 else { return }
        connectSamples.append((seconds * 10).rounded() / 10)
        if connectSamples.count > Self.maxSamples { connectSamples.removeFirst(connectSamples.count - Self.maxSamples) }
    }

    /// Typical connect time of this device.
    var typicalConnectTime: TimeInterval? {
        guard !connectSamples.isEmpty else { return nil }
        let sorted = connectSamples.sorted()
        return sorted[sorted.count / 2]
    }

    /// Slow headphones get more time: twice the slowest recent connect plus 3 s, within 15–30 s. Never
    /// below the default 15 s, so a pair that once connected quickly still has room on a slow day
    /// (a timed-out connect is not measured and could not raise the limit again).
    /// nil until two connects were measured (the default 15 s applies).
    var learnedConnectTimeout: TimeInterval? {
        guard connectSamples.count >= 2, let slowest = connectSamples.max() else { return nil }
        return min(Self.maxTimeout, max(Self.minTimeout, (slowest * 2 + 3).rounded()))
    }
}

@MainActor
final class DeviceSettingsStore: ObservableObject {
    static let shared = DeviceSettingsStore()
    static let defaultsKey = "deviceSettings"

    @Published private(set) var all: [String: DeviceSettings] = [:]
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: Self.defaultsKey),
           let decoded = try? JSONDecoder().decode([String: DeviceSettings].self, from: data) {
            all = decoded
        }
    }

    subscript(address: String) -> DeviceSettings {
        all[DeviceIdentity.normalizedAddress(address)] ?? DeviceSettings()
    }

    func update(_ address: String, _ body: (inout DeviceSettings) -> Void) {
        guard !address.isEmpty else { return }
        let key = DeviceIdentity.normalizedAddress(address)
        var s = all[key] ?? DeviceSettings()
        body(&s)
        guard s != all[key] else { return }
        all[key] = s
        if let data = try? JSONEncoder().encode(all) { defaults.set(data, forKey: Self.defaultsKey) }
    }

    func forget(_ address: String) {
        all[DeviceIdentity.normalizedAddress(address)] = nil
        if let data = try? JSONEncoder().encode(all) { defaults.set(data, forKey: Self.defaultsKey) }
    }

    /// `changed`: the user just set it. Reading the volume alone does not bring back a record that was reset.
    func rememberVolume(_ volume: Double, for address: String, changed: Bool = false) {
        let key = DeviceIdentity.normalizedAddress(address)
        guard all[key]?.rememberVolume ?? changed else { return }
        update(key) { $0.volume = volume.rounded() }
    }

    /// Per device choice, then the brand's default, then the global switch.
    func effectiveAutoPull(address: String, brand: BrandMatch?, global: Bool) -> Bool {
        self[address].autoPull ?? brand?.behavior.autoPullDefault ?? global
    }

    func displayName(address: String, fallback: String) -> String {
        guard let n = self[address].nickname?.trimmingCharacters(in: .whitespaces), !n.isEmpty else { return fallback }
        return n
    }
}

extension AudioDevices {
    static func hasInput(_ dev: AudioObjectID) -> Bool {
        var addr = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyStreams,
                                              mScope: kAudioObjectPropertyScopeInput,
                                              mElement: kAudioObjectPropertyElementMain)
        var size: UInt32 = 0
        return AudioObjectGetPropertyDataSize(dev, &addr, 0, nil, &size) == noErr && size > 0
    }

    static func isBuiltIn(_ dev: AudioObjectID) -> Bool {
        var transport: UInt32 = 0
        var size = UInt32(MemoryLayout<UInt32>.size)
        var addr = AudioObjectPropertyAddress(mSelector: kAudioDevicePropertyTransportType,
                                              mScope: kAudioObjectPropertyScopeGlobal,
                                              mElement: kAudioObjectPropertyElementMain)
        guard AudioObjectGetPropertyData(dev, &addr, 0, nil, &size, &transport) == noErr else { return false }
        return transport == kAudioDeviceTransportTypeBuiltIn
    }

    /// The Mac's own microphone (MacBook, iMac; nil on a Mac mini without one).
    static func builtInInput() -> AudioObjectID? {
        all().first { hasInput($0) && isBuiltIn($0) }
    }

    /// Identify a CoreAudio Bluetooth endpoint by its address-bearing UID, e.g. AA-BB-CC-DD-EE-FF:input.
    nonisolated static func isDevice(uid: String?, bluetooth: Bool, of address: String) -> Bool {
        guard bluetooth, let uid else { return false }
        let normalized = DeviceIdentity.normalizedAddress(address)
        guard normalized.range(of: #"^([0-9A-F]{2}:){5}[0-9A-F]{2}$"#, options: .regularExpression) != nil else { return false }
        let upperUID = uid.uppercased()
        let dashed = normalized.replacingOccurrences(of: ":", with: "-")
        return [dashed, normalized].contains { upperUID == $0 || upperUID.hasPrefix($0 + ":") }
    }

    static func isBluetoothEndpoint(_ device: AudioObjectID, of address: String) -> Bool {
        isDevice(uid: uid(device), bluetooth: isBluetooth(device), of: address)
    }

    static func verifiedBluetoothOutput(address: String) -> AudioObjectID? {
        if let active = defaultDevice(input: false), isBluetoothEndpoint(active, of: address) { return active }
        return all().first { hasOutput($0) && isBluetoothEndpoint($0, of: address) }
    }

    /// When these headphones (and only these: not another Bluetooth microphone the user picked) became
    /// the input, puts the Mac's microphone back. Keeps them on the high-quality A2DP profile.
    /// Returns true when it changed the input.
    @discardableResult
    static func keepMacMicrophone(address: String) -> Bool {
        guard let input = defaultDevice(input: true), isBluetoothEndpoint(input, of: address),
              let mac = builtInInput(), mac != input else { return false }
        return setDefault(mac, input: true)
    }
}
