import Foundation
@preconcurrency import IOBluetooth

// MARK: - Device identification

/// What we know about a paired Bluetooth device before talking to it.
struct DeviceIdentity: Equatable {
    var name: String
    /// "AA:BB:CC:DD:EE:FF"
    var address: String
    /// From the device's PnP (Device ID) SDP record, when macOS has cached it.
    var vendorID: UInt16?
    var productID: UInt16?
    /// Known service UUIDs (uppercase) found in the cached SDP records.
    var serviceUUIDs: Set<String> = []
    /// Headphones, headset, earbuds or speaker (not a keyboard, mouse or game controller).
    var isAudio: Bool
    var isConnected: Bool = false
    /// Bluetooth minor device class (audio/video major class), when macOS has it.
    var minorClass: UInt32? = nil

    /// Headphones, earbuds or a speaker (only picks the icon for non-Sony devices).
    var audioForm: AudioForm { AudioForm.classify(name: name, minorClass: minorClass) }

    /// The name in capitals without spaces and punctuation: brands write "LIVE770NC" and "LIVE 770NC".
    /// "+" stays, it is a different model.
    var squashedName: String { Self.squash(name) }

    static func squash(_ s: String) -> String {
        String(s.uppercased().filter { $0.isLetter || $0.isNumber || $0 == "+" })
    }

    static func normalizedAddress(_ s: String) -> String {
        s.uppercased().replacingOccurrences(of: "-", with: ":")
    }
}

/// What kind of audio device it is, from the Bluetooth class and the name. Only used for the icon.
enum AudioForm: Equatable {
    case headphones, earbuds, speaker

    var symbol: String {
        switch self {
        case .headphones: return "headphones"
        case .earbuds: return "earbuds"
        case .speaker: return "hifispeaker"
        }
    }

    private static let earbudWords = ["buds", "pods", "earbud", "wf-", "in-ear", "true wireless", "tws", "ear (", "freeclip"]
    private static let speakerWords = ["speaker", "soundlink", "srs-", "boom", "flip", "charge", "xtreme", "beosound", "ult field", "soundcore motion"]

    static func classify(name: String, minorClass: UInt32?) -> AudioForm {
        let n = name.lowercased()
        let words = n.split { !$0.isLetter && !$0.isNumber }
        if earbudWords.contains(where: n.contains) || words.contains("ear") { return .earbuds }
        if speakerWords.contains(where: n.contains) { return .speaker }
        // Audio/video minor classes: 5 loudspeaker, 8 car audio, 10 HiFi audio.
        if let m = minorClass, [5, 8, 10].contains(m) { return .speaker }
        return .headphones
    }
}

enum KnownService {
    static let audioSink = "0000110B-0000-1000-8000-00805F9B34FB"      // A2DP sink
    static let handsFree = "0000111E-0000-1000-8000-00805F9B34FB"      // HFP
    static let headset = "00001108-0000-1000-8000-00805F9B34FB"        // HSP
    static let audio: Set<String> = [audioSink, handsFree, headset]
}

enum VendorID {
    static let sony: UInt16 = 0x054C
}

// MARK: - Adapter API

enum AdapterKind: String {
    /// Sony's own control protocol (RFCOMM).
    case sony
    /// Any paired Bluetooth headphones, through macOS only (IOBluetooth + CoreAudio).
    case generic
    /// Experimental, off by default: generic layer + Google Fast Pair Message Stream (read-only).
    case fastPair
    /// Experimental, off by default: generic layer + Sennheiser control channel (read-only).
    case sennheiser
    /// Experimental, off by default: generic layer + Bose BMAP (battery, mode, EQ, source; no cloud-auth writes).
    case bose
    case huawei, technics, jbl, samsung, cmf, redmi, qcy, realme   // experimental, own switch (off by default): HuaweiAdapter.swift

    /// Driven through macOS (connect, playback, auto switch) rather than Sony's session.
    var usesMacLayer: Bool { self != .sony }
    /// An experimental brand adapter on top of the macOS layer (logs every reply it reads).
    var isBrandAdapter: Bool { self != .sony && self != .generic }
}

/// Receives connection and status changes from an adapter (the `HeadphoneController`).
@MainActor
protocol AdapterHost: AnyObject {
    func adapter(_ adapter: HeadphoneAdapter, didChange state: HeadphoneController.ConnectionState)
    func adapter(_ adapter: HeadphoneAdapter, didUpdateBattery battery: BatteryLevels)
    func adapterLog(_ line: String)
}

/// Talks to one family of headphones. The controller keeps the published state; an adapter
/// translates connect / disconnect / playback / status requests into what its devices understand.
@MainActor
protocol HeadphoneAdapter: AnyObject {
    static var kind: AdapterKind { get }
    /// How well this adapter fits the device: 0 = cannot drive it, higher wins.
    static func matchScore(_ identity: DeviceIdentity) -> Int

    var identity: DeviceIdentity { get }
    /// What this adapter can do for its device.
    var capabilities: HeadphoneCapabilities { get }

    func connect()
    func disconnect()
    /// Brings playback (back) to this Mac.
    func pullToMac()
    /// Playback started on the Mac while the headphones are elsewhere.
    /// `started` runs only when a switch really begins.
    func playbackStartedOnMac(started: () -> Void)
    /// Periodic status refresh (battery…).
    func refreshStatus()
}

extension HeadphoneAdapter {
    var kind: AdapterKind { Self.kind }
    var controlLevel: ControlLevel { capabilities.controlLevel }
}

enum AdapterRegistry {
    /// Most specific first; the generic adapter takes every remaining audio device.
    @MainActor static let adapters: [HeadphoneAdapter.Type] = [SonyHeadsetAdapter.self, GenericBluetoothAdapter.self]

    static let sonyEnabledKey = "brandSonyAdapterEnabled"
    static var sonyEnabled: Bool { UserDefaults.standard.object(forKey: sonyEnabledKey) as? Bool ?? true }

    /// The best adapter for the device, or nil when it is not something we can drive (e.g. a game controller).
    @MainActor static func adapterType(for identity: DeviceIdentity, sonyEnabled: Bool = AdapterRegistry.sonyEnabled) -> HeadphoneAdapter.Type? {
        let scored = adapters.filter { sonyEnabled || $0.kind != .sony }
            .map { ($0, $0.matchScore(identity)) }.filter { $0.1 > 0 }
        return scored.max { $0.1 < $1.1 }?.0
    }

    @MainActor static func kind(for identity: DeviceIdentity, sonyEnabled: Bool = AdapterRegistry.sonyEnabled) -> AdapterKind? {
        adapterType(for: identity, sonyEnabled: sonyEnabled)?.kind
    }

    /// Every service UUID some adapter looks at.
    @MainActor static var probedServices: Set<String> {
        KnownService.audio.union(SonyControlService.identifiers).union(ExperimentalAdapters.serviceUUIDs)
    }
}

// MARK: - Bluetooth device seam (lets the generic adapter be tested without real devices)

@MainActor
protocol BluetoothDeviceHandle: AnyObject {
    var displayName: String { get }
    var address: String { get }
    var isConnectedNow: Bool { get }
    /// Asks macOS to bring up the connection (A2DP/HFP follow automatically) and returns at once: headphones
    /// that are off keep a page waiting for seconds, and the menu must not wait with it. The caller polls
    /// `isConnectedNow`; `failed` runs when macOS gave up on the headphones.
    @discardableResult func openInBackground(failed: @escaping @MainActor () -> Void) -> Bool
    @discardableResult func close() -> Bool
}

/// One page of a Bluetooth device without blocking the caller (main thread only). IOBluetooth does not
/// keep its target, so the page keeps itself until macOS answers.
final class BluetoothPage: NSObject {
    nonisolated(unsafe) private static var running: Set<BluetoothPage> = []
    private let address: String
    private let ended: (IOReturn) -> Void

    private init(address: String, ended: @escaping (IOReturn) -> Void) {
        self.address = address
        self.ended = ended
    }

    /// macOS is still busy with a page of these headphones, also when they already count as connected.
    static func isRunning(for address: String) -> Bool { running.contains { $0.address == address } }

    /// `ended` is called later on the main thread, and only when the page could be started.
    static func start(_ device: IOBluetoothDevice, ended: @escaping (IOReturn) -> Void) -> IOReturn {
        let page = BluetoothPage(address: LinkSettling.key(device), ended: ended)
        running.insert(page)
        let status = device.openConnection(page)
        if status != kIOReturnSuccess { running.remove(page) }
        return status
    }

    @objc func connectionComplete(_ device: IOBluetoothDevice?, status: IOReturn) {
        DispatchQueue.main.async {
            guard Self.running.remove(self) != nil else { return }
            if status == kIOReturnSuccess { LinkSettling.cameUp(self.address) }
            self.ended(status)
        }
    }
}

/// Right after headphones connect, macOS sets up their sound and reads their service list. A control
/// channel asked for in that time never gets an answer, and macOS then refuses every further request until
/// the headphones disconnect (WH-1000XM5, 25 December 2026: asked 7 ms after the connection, while the sound
/// needed 1.2 s and the service list 1.9 s). Main thread only.
enum LinkSettling {
    static let time: TimeInterval = 3
    nonisolated(unsafe) private static var upSince: [String: Date] = [:]

    static func key(_ device: IOBluetoothDevice) -> String { DeviceIdentity.normalizedAddress(device.addressString ?? "") }

    static func cameUp(_ address: String, at date: Date = Date()) { upSince[address] = date }

    static func cameUp(_ address: String, after date: Date) -> Bool { upSince[address].map { $0 > date } ?? false }

    /// How long a control channel to connected headphones still has to wait.
    static func remaining(_ address: String, now: Date = Date()) -> TimeInterval {
        if BluetoothPage.isRunning(for: address) { return time }
        guard let since = upSince[address] else { return 0 }
        return min(time, max(0, time - now.timeIntervalSince(since)))
    }
}

extension IOBluetoothDevice: BluetoothDeviceHandle {
    var displayName: String { name ?? addressString ?? L("Kulaklık") }
    var address: String { DeviceIdentity.normalizedAddress(addressString ?? "") }
    var isConnectedNow: Bool { isConnected() }
    func openInBackground(failed: @escaping @MainActor () -> Void) -> Bool {
        isConnected() || BluetoothPage.start(self) { status in
            if status != kIOReturnSuccess { MainActor.assumeIsolated { failed() } }
        } == kIOReturnSuccess
    }
    func close() -> Bool { closeConnection() == kIOReturnSuccess }

    @MainActor var identity: DeviceIdentity {
        var id = DeviceIdentity(name: name ?? "", address: address, isAudio: false, isConnected: isConnected())
        for uuid in AdapterRegistry.probedServices where Self.has(self, service: uuid) {
            id.serviceUUIDs.insert(uuid)
        }
        // Bluetooth major device class 0x04 = audio/video.
        id.isAudio = deviceClassMajor == BluetoothDeviceClassMajor(kBluetoothDeviceClassMajorAudio)
            || !id.serviceUUIDs.isDisjoint(with: KnownService.audio)
        if deviceClassMajor == BluetoothDeviceClassMajor(kBluetoothDeviceClassMajorAudio) { id.minorClass = UInt32(deviceClassMinor) }
        if let pnp = getServiceRecord(for: IOBluetoothSDPUUID(uuid16: BluetoothSDPUUID16(kBluetoothSDPUUID16ServiceClassPnPInformation.rawValue))) {
            id.vendorID = pnp.getAttributeDataElement(0x0201)?.getNumberValue()?.uint16Value
            id.productID = pnp.getAttributeDataElement(0x0202)?.getNumberValue()?.uint16Value
        }
        return id
    }

    private static func has(_ device: IOBluetoothDevice, service uuid: String) -> Bool {
        guard let u = UUID(uuidString: uuid)?.uuid else { return false }
        var b = [u.0, u.1, u.2, u.3, u.4, u.5, u.6, u.7, u.8, u.9, u.10, u.11, u.12, u.13, u.14, u.15]
        return device.getServiceRecord(for: IOBluetoothSDPUUID(bytes: &b, length: 16)) != nil
    }
}

extension HeadphoneAdapter {
    func playbackStartedOnMac() { playbackStartedOnMac(started: {}) }
}
