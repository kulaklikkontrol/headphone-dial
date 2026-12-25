import Foundation
@preconcurrency import IOBluetooth

// Experimental brand adapters (Fast Pair, Sennheiser). They are OFF unless the user turns on
// "Experimental brand adapters" in Settings, and none of them has been tested on real hardware.
// With the switch off every non-Sony device gets exactly the generic adapter, as before.
// Sources and licences of each protocol: docs/protocols and Resources/ThirdPartyNotices.txt.

enum ExperimentalAdapters {
    static let defaultsKey = "experimentalAdapters"

    /// User switch in Settings; false by default.
    static var isEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: defaultsKey) }
        set { UserDefaults.standard.set(newValue, forKey: defaultsKey) }
    }

    /// Per adapter switch (Settings > Brands). Falls back to the old single switch, so 1.3 (5) users keep their choice.
    static func isEnabled(_ kind: AdapterKind) -> Bool {
        let key = "\(defaultsKey).\(kind.rawValue)"
        if UserDefaults.standard.object(forKey: key) != nil { return UserDefaults.standard.bool(forKey: key) }
        return isEnabled
    }

    static func setEnabled(_ kind: AdapterKind, _ on: Bool) {
        UserDefaults.standard.set(on, forKey: "\(defaultsKey).\(kind.rawValue)")
    }

    /// Most specific first.
    @MainActor static let adapters: [VendorLayerAdapter.Type] = [SennheiserAdapter.self, BoseAdapter.self,
        BoseQC35Adapter.self,                                   // docs/protocols/bose-qc35.md (first generation)
        HuaweiAdapter.self,                                     // docs/protocols/huawei.md (FreeBuds Pro 5)
        TechnicsAdapter.self,                                   // docs/protocols/technics.md (EAH-AZ100)
        JBLAdapter.self,                                        // docs/protocols/jbl.md (LIVE 770NC, LE)
        JBLTuneAdapter.self,                                    // docs/protocols/jbl.md (Tune 770NC / 670NC)
        CMFAdapter.self,                                        // docs/protocols/nothing-cmf.md (CMF Buds Pro 2)
        RedmiAdapter.self,                                      // docs/protocols/redmi.md (REDMI Buds 8 Pro)
        QCYAdapter.self,                                        // docs/protocols/qcy.md (MeloBuds Pro, LE)
        RealmeAdapter.self,                                     // docs/protocols/realme.md (Buds Air7 Pro)
        SamsungBudsAdapter.self, SamsungBuds2019Adapter.self,   // docs/protocols/samsung.md (old generation only)
        FastPairAdapter.self]

    @MainActor static var serviceUUIDs: Set<String> { Set(adapters.map { $0.serviceUUID }.filter { !$0.isEmpty }) }

    /// The experimental adapter that fits the device, if any.
    /// `enabled` nil: each adapter's own switch.
    @MainActor static func adapterType(for identity: DeviceIdentity, enabled: Bool? = nil) -> VendorLayerAdapter.Type? {
        let scored = adapters.filter { enabled ?? isEnabled($0.kind) }
            .map { ($0, $0.matchScore(identity)) }.filter { $0.1 > 0 }
        return scored.max { $0.1 < $1.1 }?.0
    }
}

/// An adapter that drives the device through macOS (connect, playback, auto switch, battery).
/// The generic adapter, and every experimental adapter on top of it.
@MainActor
protocol MacLayerAdapter: HeadphoneAdapter {
    /// Another adapter took over: stop polling, leave the device as it is.
    func deactivate()
    /// The headphones dropped the connection.
    func connectionLost()
    /// Pages the headphones without UI or error (experimental Mac handoff).
    func connectQuietly()
    /// True when the Mac's current output is these headphones.
    var isMacOutput: Bool { get }
    /// Connect timeout learned for this device (nil: the default).
    var connectTimeoutOverride: TimeInterval? { get set }
}

extension GenericBluetoothAdapter: MacLayerAdapter {}

extension AdapterRegistry {
    /// The adapter for headphones that are not Sony: an experimental one when the user turned them
    /// on and one fits, otherwise the generic adapter.
    @MainActor static func makeMacLayerAdapter(device: BluetoothDeviceHandle, identity: DeviceIdentity, host: AdapterHost,
                                               experimental: Bool? = nil) -> MacLayerAdapter {
        if experimental != false, let type = ExperimentalAdapters.adapterType(for: identity, enabled: experimental) {
            return type.init(device: device, identity: identity, host: host)
        }
        return GenericBluetoothAdapter(device: device, identity: identity, host: host, battery: MacBattery(name: identity.name))
    }

    /// Which adapter `makeMacLayerAdapter` would pick.
    @MainActor static func macLayerKind(for identity: DeviceIdentity,
                                        experimental: Bool? = nil) -> AdapterKind {
        experimental == false ? .generic : ExperimentalAdapters.adapterType(for: identity, enabled: experimental)?.kind ?? .generic
    }
}

/// Base for experimental adapters: the generic adapter does everything macOS can do, and a vendor
/// RFCOMM channel opened after the connection adds read-only status (battery, mode) to the log and
/// the battery display. If the channel fails, the basic controls keep working.
@MainActor
class VendorLayerAdapter: ObservableObject, MacLayerAdapter, AdapterHost {
    class var kind: AdapterKind { .generic }
    /// RFCOMM service UUID (uppercase) of the vendor channel.
    class var serviceUUID: String { "" }
    /// SDP record names to use instead of the UUID (see `RFCOMMLink`).
    class var recordNames: [String?] { [] }
    /// Shown in the log.
    class var label: String { "" }
    /// Error code when the vendor channel closes before it ever opened.
    class var openFailureCode: String { "OPEN_FAILED" }
    class func matchScore(_ id: DeviceIdentity) -> Int { 0 }

    let identity: DeviceIdentity
    /// Untested on hardware: no extra controls in the UI.
    var capabilities: HeadphoneCapabilities { .basic }

    private(set) var basic: GenericBluetoothAdapter!
    let link: RFCOMMLink
    private let device: BluetoothDeviceHandle
    private weak var host: AdapterHost?
    private let openChannel: (BluetoothDeviceHandle, RFCOMMLink) -> Void
    private(set) var channelOpen = false
    private var channelRequested = false
    private var leaving = false
    /// Battery the headphones reported over the vendor channel (wins over macOS's numbers).
    private(set) var vendorBattery: BatteryLevels?
    private var systemBattery: BatteryLevels?
    /// Runs a body on the main actor after a delay and returns its cancel handle. Tests replace it.
    var scheduleTimer: (TimeInterval, @escaping @MainActor () -> Void) -> () -> Void = VendorLayerAdapter.mainQueueTimer
    private var cancelTimer: (() -> Void)?
    private var timerID = 0

    required convenience init(device: BluetoothDeviceHandle, identity: DeviceIdentity, host: AdapterHost) {
        self.init(device: device, identity: identity, host: host,
                  makeBasic: { GenericBluetoothAdapter(device: device, identity: identity, host: $0, battery: MacBattery(name: identity.name)) },
                  openChannel: VendorLayerAdapter.openRFCOMM)
    }

    /// Tests pass a generic adapter with fake routing / battery and a no-op channel opener.
    init(device: BluetoothDeviceHandle, identity: DeviceIdentity, host: AdapterHost,
         makeBasic: (AdapterHost) -> GenericBluetoothAdapter,
         openChannel: @escaping (BluetoothDeviceHandle, RFCOMMLink) -> Void) {
        self.device = device
        self.identity = identity
        self.host = host
        self.openChannel = openChannel
        link = RFCOMMLink(serviceUUIDs: [Self.serviceUUID], label: Self.label, recordNames: Self.recordNames)
        link.protocolKind = Self.kind
        basic = makeBasic(self)
        link.onEvent = { [weak self] event in
            MainActor.assumeIsolated { self?.handleLink(event) }
        }
    }

    private static func openRFCOMM(_ device: BluetoothDeviceHandle, _ link: RFCOMMLink) {
        if let d = device as? IOBluetoothDevice { link.connect(to: d) }
    }

    // MARK: HeadphoneAdapter / MacLayerAdapter

    func connect() { basic.connect() }
    func connectQuietly() { basic.connectQuietly() }
    func disconnect() { leave(); basic.disconnect() }
    func pullToMac() { basic.pullToMac() }
    func playbackStartedOnMac(started: () -> Void) { basic.playbackStartedOnMac(started: started) }
    func refreshStatus() {
        basic.refreshStatus()
        if channelOpen { for frame in vendorRefresh() { send(frame) } }
    }
    func deactivate() { leave(); basic.deactivate() }
    func connectionLost() { leave(); basic.connectionLost() }
    var isMacOutput: Bool { basic.isMacOutput }
    var connectTimeoutOverride: TimeInterval? {
        get { basic.connectTimeoutOverride }
        set { basic.connectTimeoutOverride = newValue }
    }

    // MARK: AdapterHost (events from the generic adapter are passed on as this adapter's)

    func adapter(_ adapter: HeadphoneAdapter, didChange state: HeadphoneController.ConnectionState) {
        host?.adapter(self, didChange: state)
        switch state {
        case .connected: openChannelOnce()
        case .disconnected: closeChannel()
        default: break
        }
    }

    func adapter(_ adapter: HeadphoneAdapter, didUpdateBattery battery: BatteryLevels) {
        systemBattery = battery
        host?.adapter(self, didUpdateBattery: mergedBattery)
    }

    func adapterLog(_ line: String) { host?.adapterLog(line) }

    // MARK: Vendor channel

    private func openChannelOnce() {
        guard !channelRequested else { return }
        channelRequested = true
        log(L("deneysel kanal açılıyor (donanımda test edilmedi)"))
        openChannel(device, link)
    }

    /// The connection itself ends, not only the brand channel: macOS's number is no news either, and
    /// must not reach the battery history or the low-battery alert.
    private func leave() {
        leaving = true
        closeChannel()
        leaving = false
    }

    private func closeChannel() {
        channelRequested = false
        disarmTimer()
        guard channelOpen || link.device != nil else { return }
        channelOpen = false
        link.close()
        vendorChannelEnded()
    }

    /// RFCOMM events (internal so tests can drive the session without a radio).
    func handleLink(_ event: RFCOMMLink.Event) {
        stateWillChange()
        switch event {
        case .linkUp:
            break
        case .unreachable:
            handleLink(.closed(L("Kulaklığa bağlanılamadı. Açık ve yakında olduğundan emin olun.")))
        case .opened:
            channelOpen = true
            log(L("kanal açık"))
            for frame in channelDidOpen() { send(frame) }
        case .data(let bytes):
            // RX events are recorded per frame by the subclass parsers (`noted`), not per chunk.
            for frame in receive(bytes) { send(frame) }
        case .closed(let message):
            let wasOpen = channelOpen
            channelOpen = false
            disarmTimer()
            if let message, message != L("Kulaklık bağlantısı kesildi.") {
                DiagnosticsLog.shared.error(Self.kind, code: wasOpen ? "CHANNEL_CLOSED" : Self.openFailureCode, detail: message)
            }
            log(String(format: L("kanal kapandı%@; temel kontroller sürüyor"), message.map { ": \($0)" } ?? ""))
            vendorChannelEnded()
        case .log(let line):
            log(line)
        }
    }

    // MARK: Time-out timer (one per adapter; never fires after the channel closed)

    /// Calls `vendorTimerFired()` after `delay` while the channel stays open; replaces the timer set before.
    func armTimer(after delay: TimeInterval) {
        disarmTimer()
        let id = timerID
        cancelTimer = scheduleTimer(Swift.max(0, delay)) { [weak self] in
            // A replaced or cancelled timer that still runs (fake schedulers, a race with cancel) does nothing.
            guard let self, self.timerID == id, self.cancelTimer != nil, self.channelOpen else { return }
            self.cancelTimer = nil
            self.stateWillChange()
            for frame in self.vendorTimerFired() { self.send(frame) }
        }
    }

    func disarmTimer() {
        cancelTimer?()
        cancelTimer = nil
        timerID &+= 1
    }

    var timerArmed: Bool { cancelTimer != nil }

    nonisolated static func mainQueueTimer(_ delay: TimeInterval, _ body: @escaping @MainActor () -> Void) -> () -> Void {
        let item = DispatchWorkItem { MainActor.assumeIsolated { body() } }
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
        return { item.cancel() }
    }

    private func send(_ frame: [UInt8]) {
        if !link.write(frame) { log(String(format: L("⚠︎ yazılamadı: %@"), Self.hex(frame))) }
    }

    /// The brand section observes the adapter itself: SwiftUI does not redraw a view whose only input
    /// is the same object, so without this the switches kept showing the value read at first.
    func stateWillChange() { objectWillChange.send() }

    func log(_ line: String) { host?.adapterLog("[\(Self.label), \(L("deneysel"))] \(line)") }

    /// Every frame the subclass parsed out of a chunk is its own RX event in the diagnostics report
    /// (own command and length). The parsers keep every header field, so `bytes` is the wire frame.
    func noted<F>(_ frames: [F], _ bytes: (F) -> [UInt8]?) -> [F] {
        for frame in frames { if let b = bytes(frame) { DiagnosticsLog.shared.received(b, kind: Self.kind) } }
        return frames
    }

    /// Logs the line and records it as a structured error: TIMEOUT, ACTIVATION_TIMEOUT, LE_TIMEOUT,
    /// LE_FAIL, PROTOCOL_ERROR(…), AUTH_REQUIRED, PARSE. The line must not carry "⚠︎" (that one is
    /// already recorded as ADAPTER by the controller).
    func logFailure(_ code: String, _ line: String) {
        DiagnosticsLog.shared.error(Self.kind, code: code, detail: line)
        log(line)
    }

    /// Called by subclasses when the headphones report their batteries.
    func reportBattery(_ levels: BatteryLevels) {
        vendorBattery = levels
        host?.adapter(self, didUpdateBattery: mergedBattery)
    }

    /// The headphones no longer report: macOS's number is shown again instead of an old one.
    func withdrawBattery() {
        guard let v = vendorBattery, !v.isEmpty else { return }
        vendorBattery = nil
        if !leaving { host?.adapter(self, didUpdateBattery: mergedBattery) }
    }

    /// The headphones' own numbers when they sent any, otherwise what macOS reports.
    private var mergedBattery: BatteryLevels {
        if let v = vendorBattery, !v.isEmpty { return v }
        return systemBattery ?? BatteryLevels()
    }

    // MARK: Subclass hooks

    /// Frames to send once the channel is open.
    func channelDidOpen() -> [[UInt8]] { [] }
    /// Handles bytes from the headphones; returns frames to send back.
    func receive(_ bytes: [UInt8]) -> [[UInt8]] { [] }
    /// Frames to send on a status refresh while the channel is open.
    func vendorRefresh() -> [[UInt8]] { [] }
    /// The channel closed: forget what was only true while it was open.
    func vendorChannelEnded() {}
    /// The timer set with `armTimer` ran out while the channel was open; returns frames to send.
    func vendorTimerFired() -> [[UInt8]] { [] }

    static func hex(_ bytes: [UInt8]) -> String { bytes.map { String(format: "%02X", $0) }.joined(separator: " ") }
}
