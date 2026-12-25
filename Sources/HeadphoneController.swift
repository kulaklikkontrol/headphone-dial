import AppKit
import Foundation
@preconcurrency import IOBluetooth
import SwiftUI

/// Holds headphone state for the UI, profiles, rules, widgets and Shortcuts, and routes requests
/// to the adapter driving the current headphones.
///
/// Every setting starts as `nil` and only appears in the UI once the headphones report it,
/// so features a model does not have simply stay hidden.
@MainActor
final class HeadphoneController: ObservableObject {
    static let shared = HeadphoneController()

    enum ConnectionState: Equatable {
        case searching, connecting, connected, disconnected(String?)
    }

    // Connection
    @Published var state: ConnectionState = .searching {
        didSet { if state != oldValue { brandStateChanged(from: oldValue) } }
    }
    @Published var deviceName: String = L("Kulaklık")
    @Published var model: SonyModel = .wh1000xm5
    @Published var sonyDevices: [IOBluetoothDevice] = []
    @Published var isDemo = false
    /// "Switch when audio starts on the Mac" as set in the demo; the real setting stays as it is.
    @Published var demoAutoPull: Bool?
    private var profileBeforeDemo: UUID?
    private var disconnectedBeforeDemo = false
    /// Where battery levels are kept; none in tests and previews, unless a test sets its own.
    var batteryHistory: BatteryHistory? = HeadphoneController.defaultBatteryHistory(preview: HeadphoneController.previewMode)
    static func defaultBatteryHistory(preview: Bool) -> BatteryHistory? { preview ? nil : .shared }
    /// One-line note the demo banner shows instead of its usual caption (demo tour).
    @Published var demoNote: String?

    // Adapter driving the current device and what it can do. The UI, profiles, rules, widgets and
    // Shortcuts follow `capabilities`.
    @Published private(set) var adapterKind: AdapterKind = .sony
    @Published private(set) var capabilities: HeadphoneCapabilities = [.connection]
    /// Every paired device some adapter can drive (Sony first).
    @Published var audioDevices: [IOBluetoothDevice] = []
    private(set) var activeAdapter: HeadphoneAdapter?
    /// The adapter driving non-Sony headphones through macOS (generic, or an experimental brand adapter).
    var genericAdapter: MacLayerAdapter? { activeAdapter as? MacLayerAdapter }
    var controlLevel: ControlLevel { capabilities.controlLevel }
    /// A Sony model checked on real hardware (WH-1000XM5). Everything else is experimental / untested.
    var isHardwareTested: Bool {
        guard adapterKind == .sony else { return false }
        if isDemo { return model.verifiedOnHardware }
        guard let identity = selectedSony?.identity ?? activeAdapter?.identity,
              let match = BrandCatalog.match(identity), case .productID = match.reason else { return false }
        return match.brand.id == "sony" && match.model?.verifiedOnHardware == true
    }
    func has(_ c: HeadphoneCapabilities) -> Bool { capabilities.isSuperset(of: c) }
    /// Left / right / case batteries apply (Sony earbuds, or other earbuds macOS reports that way).
    var isEarbuds: Bool { adapterKind.usesMacLayer ? (batteryLeft != nil || batteryRight != nil) : model.form == .inEar }
    /// Header icon; other brands use the Bluetooth class / name (headphones, earbuds or speaker).
    var deviceSymbol: String {
        if isEarbuds { return "earbuds" }
        if adapterKind.usesMacLayer, let form = genericAdapter?.identity.audioForm { return form.symbol }
        return "headphones"
    }
    private var genericDisconnectNote: IOBluetoothUserNotification?

    // Brand
    /// Brand and model of the current headphones (BrandCatalog), nil when unknown.
    @Published private(set) var brandMatch: BrandMatch?
    /// Brand welcome to show (first connect of these headphones).
    @Published var welcomeMatch: BrandMatch?
    var connectStartedAt: Date?
    var welcomeAddress: String?
    var volumeRestoreUntil = Date.distantPast
    /// The output has no adjustable volume (HDMI screens): the slider would do nothing.
    @Published private(set) var outputVolumeFixed = false
    var pendingVolumeRestore: VolumeRestore.Observation?
    /// Keyboard volume keys and output changes; nil in tests and previews.
    private(set) var outputVolume: OutputVolumeMonitor?
    private var volumeSetAt = Date.distantPast

    // Info
    @Published var firmware: String?
    @Published var battery: Int?
    @Published var charging = false
    @Published var codec: PlaybackCodec?
    // True wireless earbuds
    @Published var batteryLeft: Int?
    @Published var batteryRight: Int?
    @Published var batteryCase: Int?

    // Ambient sound control
    @Published var noiseMode: ListeningMode?
    @Published var ambientLevel: Double = 20
    private var ambientDragging = false
    @Published var focusOnVoice = false
    /// Adaptive ambient sound (WH-1000XM6).
    @Published var autoAmbient: Bool?

    // Equalizer
    @Published var eqPreset: EqualizerPreset?
    @Published var eqPresets: [EqualizerPreset] = []
    @Published var clearBass: Double = 0
    @Published var eqBands: [Double] = [0, 0, 0, 0, 0]
    @Published var eqHasClearBass = true
    @Published var eqRange: Double = 10                    // bands go from -range to +range

    var eqBandNames: [String] {
        switch eqBands.count {
        case 5: return ["400", "1k", "2.5k", "6.3k", "16k"]
        case 10: return ["31", "63", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
        default: return eqBands.indices.map { "\($0 + 1)" }
        }
    }

    // Speak-to-chat
    @Published var speakToChat: Bool?
    @Published var stcSensitivity: ConversationSensitivity?
    @Published var stcTimeout: ConversationResumeDelay?

    // Sound quality
    @Published var dsee: Bool?
    @Published var preferSoundQuality: Bool?

    // Controls
    @Published var touchPanel: Bool?
    @Published var ncButtonMode: ListeningButtonCycle?
    @Published var customButton: LegacyButtonAssignment?    // v1 (WH-1000XM4)
    @Published var quickAccessDouble: TapShortcut?
    @Published var quickAccessTriple: TapShortcut?
    @Published var voiceAssistant: AssistantChoice?

    // System
    @Published var pauseWhenTakenOff: Bool?
    @Published var autoPowerOff: RemovalShutdown?
    @Published var voiceGuidance: Bool?
    @Published var multipoint: Bool?
    @Published var sidetone: Bool?

    // Multipoint devices
    @Published var pairedDevices: [PairedDevice] = [] {
        // Their names can be in the log after they are gone: a shared report masks them all.
        didSet { pairedDevices.forEach { DiagnosticsLog.shared.remember(name: $0.name, address: $0.mac) } }
    }
    @Published var pairingMode: Bool?
    @Published var maxConnectedDevices: Int?
    @Published var autoSourceSwitch: Bool?
    /// When the playing device last changed (macOS restarts its audio stream around such switches).
    var lastSourceChange = Date.distantPast

    // App preferences
    @Published var launchAtLogin = LoginItem.isEnabled || LoginItem.needsApproval
    @Published var loginItemMessage: String?
    @AppStorage("hotkeyEnabled") var hotkeyEnabled = true {
        didSet { applyHotKey() }
    }
    /// Modes the noise-mode shortcut steps through.
    @AppStorage("hotkeyCycle") var hotkeyCycle: HotKeyCycle = .all
    @AppStorage("batteryAlerts") var batteryAlerts = true
    @AppStorage("appearance") var appearance: AppAppearance = .system
    @Published var hotkeys: [HotKeyAction: HotKeyCombo] =
        Dictionary(uniqueKeysWithValues: HotKeyAction.allCases.compactMap { a in HotKeyCombo.load(for: a).map { (a, $0) } })
    @Published var hotkeyErrors: [HotKeyAction: String] = [:]
    /// App Store, TestFlight or local; experimental features follow it (see `BuildChannel`).
    @Published var buildChannel: BuildChannel = BuildChannel.fromReceipt() == .local ? .local : .appStore {
        didSet { if started, oldValue != buildChannel { applyHotKey() } }
    }
    var showsExperimental: Bool { buildChannel.showsExperimental() }
    /// DSEE Extreme as the UI offers it: TestFlight-only ("Deneysel") everywhere, like its shortcut,
    /// until it is verified on the developer's headphones again; nil hides the switch.
    var dseeControl: Bool? { showsExperimental ? dsee : nil }
    /// Shortcut actions offered in this build; DSEE from the keyboard is TestFlight-only for now.
    var availableHotKeys: [HotKeyAction] {
        HotKeyAction.allCases.filter { $0 != .toggleDsee || showsExperimental }
    }
    /// Observes the Sony frames sent and the updates the headphone reports (hardware self-test).
    var sonyTap: ((SonyTapEvent) -> Void)?
    @Published var selfTestRunning = false
    @Published var selfTestMessage: String?
    private let hotKey = GlobalHotKey()
    private var hotKeysSuspended = false
    private var lastBatteryAlert = 100

    // macOS output volume
    @Published var systemVolume: Double = 50

    // Diagnostics (kept in memory only)
    @Published var logLines: [String] = []

    let link = RFCOMMLink()
    let sonyLane = SonyCommandLane()
    private var sonyParser = SonyFrameParser()
    private var sonyFeatures = SonyFeatures()
    private(set) var selectedSony: IOBluetoothDevice?
    private var cancelSonyHandshake: (() -> Void)?
    /// Retries of the opening request while the headphone has not answered it.
    private var cancelSonyInitRetries: [() -> Void] = []
    private var sonyAwaitingInit = false
    /// Repeats of the battery read while the headphones have not answered the one sent on connecting.
    private var cancelSonyBatteryRetries: [() -> Void] = []
    static let sonyBatteryRetryDelays: [TimeInterval] = [2, 4, 8]
    /// Consecutive attempts that ended before the headphone finished the handshake.
    private(set) var sonyFailedHandshakes = 0
    /// Automatic reconnects after failed handshakes back off and then stop, so a headphone whose
    /// control channel is held elsewhere (for example by the phone app) never loops on "Connecting".
    static let sonyReconnectDelays: [TimeInterval] = [5, 15, 45]
    private var sonyWakeObserver: NSObjectProtocol?
    private enum PlaybackPull {
        case awaitingDeviceList
        case confirmingMacSlot(pollsRemaining: Int)
    }
    private var pendingPlaybackPull: PlaybackPull?
    /// "Play on Mac" waits for the connection, but not forever: hours later nobody expects the sound to move.
    var playbackPullRequestedAt = Date.distantPast
    static let playbackPullLifetime: TimeInterval = 120
    private var cancelMacSlotCheck: (() -> Void)?
    /// Delayed automatic connections; Sony and other headphones use separate lanes.
    var connectJobs = AutoConnectJobs()
    private var connectNotification: IOBluetoothUserNotification?
    private var batteryTimer: Timer?
    private let observer = BluetoothObserver()
    var userDisconnected = false
    /// The Mac handoff let the headphones go; their disconnect is not "taken by another device".
    private var handoffReleased = false
    private var started = false
    private var screenWakeObserver: NSObjectProtocol?
    /// Experimental Mac handoff for non-Sony headphones (off by default).
    lazy var macHandoff = MacHandoff(.init(
        status: { [weak self] in self?.handoffStatus() ?? .notApplicable },
        take: { [weak self] in
            ReviewPrompt.shared.autoSwitchStarted(.handoff)
            self?.genericAdapter?.connectQuietly()
        },
        release: { [weak self] in self?.releaseForOtherMac() }))

    /// Set before init to build a controller without touching Bluetooth (UI previews).
    nonisolated(unsafe) static var previewMode = false

    init() {
        sonyLane.send = { [weak self] in self?.writeSony($0) == true }
        sonyLane.log = { [weak self] in self?.log($0) }
        sonyLane.stalled = { [weak self] in self?.sonyTransportStalled() }
        sonyLane.livenessProbe = { [weak self] in
            guard let self else { return nil }
            // An unacknowledged opening request is sent again; the lane ends the attempt after three misses.
            if self.state == .connecting, self.sonyAwaitingInit { return Self.sonyInitRequest }
            guard self.canSendSony else { return nil }
            return SonyFeatures.firmwareRead
        }
        if Self.previewMode { return }
        link.onEvent = { [weak self] event in
            MainActor.assumeIsolated { self?.handle(event) }
        }
        readSystemVolume()
        // Start even if the main window is never opened (menu bar only / login item).
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated { self?.start() }
        }
    }

    // MARK: - Connection management

    func start() {
        guard !started else { return }
        started = true
        Task { [weak self] in
            let channel = await BuildChannel.detect()
            self?.buildChannel = channel
        }
        refreshDeviceList()
        BluetoothObserver.controller = self
        outputVolume = OutputVolumeMonitor { [weak self] in
            // While the slider moves, Bluetooth headphones still answer with an earlier value.
            guard let self, Date().timeIntervalSince(self.volumeSetAt) > 0.5 else { return }
            self.readSystemVolume()
        }
        connectNotification = IOBluetoothDevice.register(forConnectNotifications: observer,
                                                         selector: #selector(BluetoothObserver.deviceConnected(_:device:)))
        autoConnect()
        sonyWakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.recoverSonyAfterWake()
                self?.macHandoff.wake()
            }
        }
        screenWakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.screensDidWakeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.macHandoff.wake() }
        }
        macHandoff.update()
        applyHotKey()
        appearance.apply()
        ProfileStore.shared.start()
        WidgetBridge.shared.start()
        CommandChannel.observe { cmd in
            Task { @MainActor in try? await HeadphoneController.shared.perform(cmd) }
        }
        // Screenshots of the brand screens: -demoBrand jbl -demoModel tour-pro-3 [-demoWelcome YES]
        if let brandID = UserDefaults.standard.string(forKey: "demoBrand") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let self else { return }
                self.startDemo(brandID: brandID, modelID: UserDefaults.standard.string(forKey: "demoModel"))
                if UserDefaults.standard.bool(forKey: "demoWelcome") { self.welcomeMatch = self.brandMatch }
            }
        }
        #if DEBUG
        BrandSnapshots.runIfAsked(self)
        #endif
        #if DEBUGPROBE
        DistributedNotificationCenter.default().addObserver(forName: .init("local.xm5kontrol.debug"), object: nil, queue: .main) { [weak self] note in
            guard let s = note.object as? String else { return }
            MainActor.assumeIsolated {
                let parts = s.split(separator: " ").map(String.init)
                guard let self, !parts.isEmpty else { return }
                if parts[0] == "cmd" { self.debugCommand(Array(parts.dropFirst())); return }
                if parts[0] == "dump" { self.dumpState() }
            }
        }
        #endif
        #if DEBUGPROBE
        log(String(format: L("Mac ses düzeyi (CoreAudio): %@"), SystemVolume.get().map { String($0) } ?? L("okunamadı")))
        #endif
        if batteryAlerts { Notifier.requestPermission() }
        batteryTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.state == .connected, !self.isDemo else { return }
                if let g = self.genericAdapter {
                    g.refreshStatus()
                    self.readSystemVolume()
                    return
                }
                self.refreshSonyBattery()
                self.readSystemVolume()
            }
        }
    }


    func refreshDeviceList() {
        let paired = (IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice]) ?? []
        sonyDevices = paired.filter { Self.isSupported($0) }
        let sony = sonyDevices
        audioDevices = sony + paired.filter { d in !sony.contains(d) && Self.isGenericAudio(d) }
    }

    /// Paired headphones (or a speaker) that only the generic adapter can drive.
    private static func isGenericAudio(_ device: IOBluetoothDevice) -> Bool {
        AdapterRegistry.kind(for: device.identity) == .generic
    }

    func autoConnect() {
        guard !isDemo else { return }
        refreshDeviceList()
        let connected = sonyDevices.filter { $0.isConnected() }
        let candidate = connected.first { SonyModel.identify($0.name ?? "") != .unlisted } ?? connected.first
        if let candidate {
            connect(candidate)
        } else if let other = audioDevices.first(where: { $0.isConnected() && Self.isGenericAudio($0) }) {
            connect(other)
        } else {
            log(String(format: L("Bağlı kulaklık yok (eşleştirilmiş: %@ Sony, %@ toplam)"), String(sonyDevices.count), String(audioDevices.count)))
            showNothingConnected()
        }
    }

    /// "Connect" in the menu. macOS may not have the headphones yet (after "Disconnect", or while they
    /// are on the phone): then the connection is opened to the pair used last.
    func connectChosen() {
        // The demo's own headphones: the real ones are not touched before the demo ends.
        if isDemo { genericAdapter?.connect(); return }
        refreshDeviceList()
        if audioDevices.contains(where: { $0.isConnected() }) || !connectLastUsed() { autoConnect() }
    }

    /// False when there is no pair to connect.
    func connectLastUsed() -> Bool {
        if let g = genericAdapter {
            connectJobs.cancelAll()
            userDisconnected = false
            macHandoff.userConnected()
            g.connect()
            return true
        }
        guard let device = selectedSony ?? sonyDevices.first ?? lastGenericDevice ?? audioDevices.first else { return false }
        connect(device)
        return true
    }

    func showNothingConnected() {
        // Headphones that are being connected right now are not in the list yet; their attempt ends by itself.
        guard genericAdapter == nil || state != .connecting else { return }
        // Without Sony headphones the last used other pair stays selected, so playing audio on the
        // Mac can bring it over (auto switch) and "Play on Mac" works while it is disconnected.
        if sonyDevices.isEmpty, let d = lastGenericDevice ?? audioDevices.first {
            selectGeneric(d)
        }
        deviceName = activeAdapter?.identity.name ?? sonyDevices.first?.name ?? L("Kulaklık")
        state = .disconnected(audioDevices.isEmpty
                              ? L("Eşleştirilmiş Bluetooth kulaklık bulunamadı. Önce macOS Bluetooth ayarlarından eşleştirin.")
                              : L("Bağlı değil. Kulaklığı açın; uygulama kendiliğinden bağlanır."))
    }

    /// Connects through the adapter that fits the device: Sony's protocol, or macOS alone for other headphones.
    func connect(_ device: IOBluetoothDevice) {
        if Self.isGenericAudio(device) {
            if isDemo { stopDemo() }
            connectJobs.cancelAll()
            selectGeneric(device)
            userDisconnected = false
            macHandoff.userConnected()
            genericAdapter?.connect()
            return
        }
        sonyFailedHandshakes = 0
        // macOS no longer lets the app reach the settings of these headphones: only a new connection helps.
        // It interrupts the sound, so it happens when the user connects, not in the automatic repeats.
        connectSony(device, renewing: state != .connecting && link.needsNewConnection(to: device))
    }


    func disconnect() {
        if isDemo {
            // "Cancel" while the demo's headphones connect: the demo goes on.
            if state == .connecting, let g = genericAdapter { g.disconnect() } else { stopDemo() }
            return
        }
        UniversalHandoffClock.shared.releasedToPhone = false
        if let g = genericAdapter {
            userDisconnected = true
            connectJobs.cancelAll()
            g.disconnect()
            return
        }
        disconnectSony()
    }


    /// Clears everything learned from the previous device.
    private func resetDeviceState() {
        firmware = nil; battery = nil; charging = false; codec = nil
        lastBatteryAlert = 100
        lastSourceChange = .distantPast
        batteryLeft = nil; batteryRight = nil; batteryCase = nil
        noiseMode = nil; autoAmbient = nil
        ambientLevel = 20; focusOnVoice = false; ambientDragging = false
        eqPreset = nil; eqPresets = []
        eqBands = [0, 0, 0, 0, 0]; clearBass = 0; eqHasClearBass = true; eqRange = 10
        speakToChat = nil; stcSensitivity = nil; stcTimeout = nil
        dsee = nil; preferSoundQuality = nil
        touchPanel = nil; ncButtonMode = nil; customButton = nil
        quickAccessDouble = nil; quickAccessTriple = nil; voiceAssistant = nil
        pauseWhenTakenOff = nil; autoPowerOff = nil; voiceGuidance = nil; multipoint = nil; sidetone = nil
        pairedDevices = []; pairingMode = nil; maxConnectedDevices = nil; autoSourceSwitch = nil
    }

    fileprivate func bluetoothDeviceConnected(_ device: IOBluetoothDevice) {
        let name = device.name ?? ""
        guard !isDemo else { return }
        if !Self.isSupported(device) {
            bluetoothGenericConnected(device)
            return
        }
        sonyHeadsetAppeared(name: name) { [weak self] in
            guard device.isConnected() else { return }
            self?.connect(device)
        }
    }


    /// Hours left, measured from recent history or from the rated battery life.
    var batteryEstimate: (hours: Double, measured: Bool)? {
        guard state == .connected, adapterKind == .sony, let b = battery else { return nil }
        return BatteryHistory.shared.estimate(level: b, charging: charging, ratedHours: model.batteryHoursWithANC, device: currentAddress)
    }


    /// Menu bar icon reflecting connection and noise mode.
    var menuBarSymbol: String {
        guard state == .connected else { return "headphones.slash" }
        switch noiseMode {
        case .noiseCancelling: return "headphones.circle.fill"
        case .ambient: return "ear.fill"
        default: return "headphones"
        }
    }

    // MARK: - Demo mode (lets anyone, e.g. App Review, explore the UI without headphones)

    func startDemo() {
        connectJobs.cancelAll()
        closeSony()
        selectedSony = nil
        pendingPlaybackPull = nil
        enterDemo()
        systemVolume = 50
        use(SonyHeadsetAdapter(device: nil, identity: DeviceIdentity(name: "WH-1000XM5", address: "", isAudio: true), controller: self))
        deviceName = "WH-1000XM5 (Demo)"
        model = .wh1000xm5
        firmware = "2.5.1"; battery = 72; charging = false; codec = .aac
        noiseMode = .noiseCancelling; ambientLevel = 14; focusOnVoice = false; autoAmbient = nil
        eqPresets = EqualizerPreset.xm5Defaults; eqPreset = .manual; eqHasClearBass = true; eqRange = 10
        clearBass = 2; eqBands = [0, 1, 3, 2, -1]
        speakToChat = true; stcSensitivity = .auto; stcTimeout = .standard
        dsee = true; preferSoundQuality = true
        touchPanel = true; ncButtonMode = .cancellingAndAmbient; customButton = nil
        quickAccessDouble = .off; quickAccessTriple = .off; voiceAssistant = .mobile
        pauseWhenTakenOff = true; autoPowerOff = .whenTakenOff; voiceGuidance = true; multipoint = true
        pairingMode = false; autoSourceSwitch = true; maxConnectedDevices = 2
        pairedDevices = [
            PairedDevice(mac: "00:00:00:00:00:01", name: "MacBook", connected: true, playing: true),
            PairedDevice(mac: "00:00:00:00:00:02", name: "iPhone", connected: true, playing: false),
            PairedDevice(mac: "00:00:00:00:00:03", name: "iPad", connected: false, playing: false),
        ]
        state = .connected
        log(L("Demo modu başlatıldı (kulaklığa komut gönderilmez)"))
    }

    /// Demo of another brand: the generic layer with a fake device (nothing is sent anywhere).
    func startDemo(brandID: String, modelID: String? = nil) {
        guard let brand = BrandCatalog.brand(id: brandID),
              let model = modelID.flatMap(brand.model(id:)) ?? brand.models.first else { return }
        if brandID == "sony", model.verifiedOnHardware == true { startDemo(); return }
        connectJobs.cancelAll()
        closeSony()
        selectedSony = nil
        pendingPlaybackPull = nil
        enterDemo()
        systemVolume = 50
        let levels = model.isTrueWireless ? BatteryLevels(left: 80, right: 75, caseLevel: 60) : BatteryLevels(main: 68)
        let adapter = GenericBluetoothAdapter(device: DemoBluetoothDevice(name: model.name),
                                              identity: DeviceIdentity(name: model.name, address: "", isAudio: true),
                                              host: self, routing: DemoAudioRouting(moved: { [weak self] in
                                                  self?.demoNote = String(format: L("Ses çıkışı: %@"), model.name)
                                              }), battery: DemoBattery(levels: levels))
        use(adapter)
        brandMatch = BrandMatch(brand: brand, model: model, reason: .modelName(BrandCatalog.normalize(model.name)))
        adapter.connect()
        deviceName = "\(model.name) (Demo)"
        log(String(format: L("Demo modu başlatıldı: %@ (kulaklığa komut gönderilmez)"), brand.displayName))
    }

    func stopDemo() {
        let search = leaveDemo()
        readSystemVolume()
        if search { autoConnect() } else {
            refreshDeviceList()
            showNothingConnected()
            state = .disconnected(L("Bağlantı kesildi."))
        }
    }

    private func enterDemo() {
        if !isDemo {
            profileBeforeDemo = ProfileStore.shared.activeProfileID
            disconnectedBeforeDemo = userDisconnected
        }
        ProfileStore.shared.activeProfileID = nil
        demoAutoPull = nil
        demoNote = nil
        isDemo = true
    }

    /// Nothing of the demo stays: not its headphones, nor the profile and the switch tried in it.
    /// False when the headphones were disconnected by hand before the demo: they stay away.
    @discardableResult
    func leaveDemo() -> Bool {
        if let a = activeAdapter, a.identity.address.isEmpty {
            genericAdapter?.deactivate()
            activeAdapter = nil
            adapterKind = .sony
            capabilities = [.connection]
            brandMatch = nil
        }
        isDemo = false
        demoNote = nil
        demoAutoPull = nil
        ProfileStore.shared.activeProfileID = profileBeforeDemo
        profileBeforeDemo = nil
        userDisconnected = disconnectedBeforeDemo
        resetDeviceState()
        state = .searching
        return !userDisconnected
    }

    // MARK: - Hotkey, login item, battery alerts

    func cycleNoiseMode() {
        // Headphones that report no noise mode (no noise cancelling) have nothing to step through.
        guard state == .connected, noiseMode != nil else { return }
        setNoiseMode(hotkeyCycle.next(after: noiseMode))
    }

    /// Saves a new combination unless it clashes with macOS, everyday app shortcuts or another
    /// action; returns the reason it was refused (also shown under the recorder).
    @discardableResult
    func setHotkey(_ combo: HotKeyCombo?, for action: HotKeyAction) -> HotKeyConflict? {
        if let combo, let conflict = HotKeyConflict.check(combo, for: action, existing: hotkeys,
                                                          enabledSystem: HotKeyConflict.enabledSymbolicHotKeys()) {
            applyHotKey()
            hotkeyErrors[action] = conflict.message
            return conflict
        }
        hotkeys[action] = combo
        HotKeyCombo.save(combo, for: action)
        if combo != nil && !hotkeyEnabled { hotkeyEnabled = true }   // didSet registers
        else { applyHotKey() }
        return nil
    }

    /// Temporarily releases the hotkeys so the recorder can capture a combination.
    func suspendHotKey(_ suspend: Bool) {
        hotKeysSuspended = suspend
        applyHotKey()
    }

    private func applyHotKey() {
        hotKey.unregisterAll()
        guard !hotKeysSuspended else { return }     // removing another shortcut meanwhile keeps them off
        hotkeyErrors = [:]
        guard hotkeyEnabled else { return }
        hotKey.setHandler { [weak self] id in
            MainActor.assumeIsolated { self?.performHotKey(HotKeyAction(rawValue: id)) }
        }
        for action in availableHotKeys {
            guard let combo = hotkeys[action] else { continue }
            let st = hotKey.register(combo, id: action.rawValue)
            if st != noErr { hotkeyErrors[action] = L("Bu kısayol başka bir uygulama tarafından kullanılıyor.") }
            log(st == noErr ? String(format: L("Kısayol %@ etkin"), combo.display) : String(format: L("⚠︎ Kısayol kaydedilemedi (%@)"), String(st)))
        }
    }

    func performHotKey(_ action: HotKeyAction?) {
        switch action {
        case .cycleMode: cycleNoiseMode()
        case .nextEq: nextEqPreset()
        case .toggleSpeakToChat: if let s = speakToChat { setSpeakToChat(!s) }
        case .playOnMac: playOnMac()
        case .nextProfile: ProfileStore.shared.applyNext()
        case .toggleDsee: if showsExperimental, let d = dsee { setDsee(!d) }
        case nil: break
        }
    }

    func nextEqPreset() {
        guard state == .connected, eqPreset != nil, !eqPresets.isEmpty else { return }
        let i = eqPresets.firstIndex { $0 == eqPreset }.map { ($0 + 1) % eqPresets.count } ?? 0
        setEqPreset(eqPresets[i])
    }

    // MARK: - Profiles

    /// Current settings as an (unnamed) profile.
    func captureProfile() -> HeadphoneProfile {
        var p = HeadphoneProfile(name: "", symbol: "slider.horizontal.3")
        p.noiseMode = noiseMode
        if noiseMode == .ambient { p.ambientLevel = Int(ambientLevel); p.focusOnVoice = focusOnVoice }
        if let e = eqPreset {
            p.eqPreset = Int(e.number)
            if e.isEditable { p.eqSteps = (eqHasClearBass ? [Int(clearBass)] : []) + eqBands.map { Int($0) } }
        }
        p.speakToChat = speakToChat
        return p
    }

    func apply(_ p: HeadphoneProfile) {
        guard state == .connected, controlLevel == .full else { return }
        // Only what these headphones have: a profile can come from another model.
        if let m = p.noiseMode, noiseMode != nil {
            // Left over from when the profile was an ambient one: not shown there, so not applied either.
            if m == .ambient {
                if let l = p.ambientLevel { ambientLevel = Double(min(20, max(1, l))) }
                if let f = p.focusOnVoice { focusOnVoice = f }
            }
            setNoiseMode(m)
        }
        if let raw = p.eqPreset.flatMap({ UInt8(exactly: $0) }), eqPreset != nil {
            let preset = EqualizerPreset(number: raw)
            // Bands saved on a model with another number of bands do not fit; the preset alone still does.
            if let steps = p.eqSteps, preset.isEditable, [eqBands.count, eqBands.count + 1].contains(steps.count) {
                eqPreset = preset
                let hasBass = steps.count == eqBands.count + 1
                if hasBass { clearBass = Double(steps[0]) }
                eqBands = steps.dropFirst(hasBass ? 1 : 0).map(Double.init)
                sendCustomEq()
            } else if eqPresets.contains(preset) {
                setEqPreset(preset)
            }
        }
        if let s = p.speakToChat, speakToChat != nil { setSpeakToChat(s) }
    }

    // MARK: - This Mac in the multipoint list

    lazy var hostAddress: String? = {
        IOBluetoothHostController.default()?.addressAsString()?
            .uppercased().replacingOccurrences(of: "-", with: ":")
    }()

    var thisMacInDeviceList: PairedDevice? {
        if isDemo { return pairedDevices.first { $0.mac == "00:00:00:00:00:01" } }
        guard let host = hostAddress else { return nil }
        return pairedDevices.first { $0.mac.uppercased() == host }
    }

    func playOnMac() {
        if isDemo {
            if let g = genericAdapter { g.pullToMac() } else if let mac = thisMacInDeviceList { switchPlayback(to: mac) }
            return
        }
        userDisconnected = false
        if let g = genericAdapter { g.pullToMac(); return }
        playOnMacSony()
        routeSonyOutputWhenReady()
    }


    // MARK: - Commands from Shortcuts, widgets and Control Center

    /// Waits up to `seconds` for the control channel (e.g. right after a cold launch by Shortcuts).
    func waitUntilConnected(_ seconds: Double = 8) async -> Bool {
        var end = Date().addingTimeInterval(seconds)
        while state != .connected {
            // Headphones that are away are looked for first; the time for the control channel comes after that.
            if link.isPaging || link.isSettling { end = Date().addingTimeInterval(seconds) }
            guard Date() < end else { break }
            try? await Task.sleep(nanoseconds: 200_000_000)
        }
        return state == .connected
    }

    /// The answers to the reads sent on connecting are in; before that nothing is known about the settings.
    var settingsReported: Bool {
        state == .connected && !isDemo && sonyLane.isIdle && (noiseMode != nil || eqPreset != nil || speakToChat != nil)
    }

    /// Right after connecting (a cold launch by Shortcuts, a widget button) the answers are still on
    /// their way: waits for the one a command needs. False when the headphones do not have the setting.
    private func waitForReport(_ known: () -> Bool) async -> Bool {
        let end = Date().addingTimeInterval(6)
        var quiet = 0
        while !known() {
            guard state == .connected, quiet < 5, Date() < end else { return false }
            try? await Task.sleep(nanoseconds: 100_000_000)
            quiet = sonyLane.isIdle ? quiet + 1 : 0
        }
        return true
    }

    /// "Play on Mac" opens the connection itself when the headphones are not on this Mac yet, like the
    /// button and the keyboard shortcut.
    func performPlayOnMac(canPull: () -> Bool, pull: () -> Void) async throws {
        if state == .searching || state == .connecting { _ = await waitUntilConnected() }
        guard state == .connected || canPull() else { throw CommandError.notConnected }
        pull()
        guard await waitUntilConnected() else { throw CommandError.notConnected }
    }

    func perform(_ cmd: RemoteCommand) async throws {
        if let g = genericAdapter {
            // Only "play on Mac" exists without the headphones' own protocol; the rest quietly does nothing.
            if case .playOnMac = cmd { g.pullToMac() } else { log(String(format: L("Komut yok sayıldı (temel kontroller): %@"), "\(cmd)")) }
            return
        }
        if case .playOnMac = cmd {
            log(String(format: L("Komut: %@"), "\(cmd)"))
            try await performPlayOnMac(canPull: { self.canHandOffAudio }, pull: { self.playOnMac() })
            return
        }
        guard await waitUntilConnected() else { throw CommandError.notConnected }
        log(String(format: L("Komut: %@"), "\(cmd)"))
        switch cmd {
        case .setMode, .cycleMode, .setNoiseCancelling, .setAmbientLevel:
            guard await waitForReport({ self.noiseMode != nil }) else { throw CommandError.notSupported }
        case .applyProfile(let id):
            guard let p = ProfileStore.shared.profile(id) else { throw CommandError.notFound }
            _ = await waitForReport {
                (p.noiseMode == nil || self.noiseMode != nil) && (p.eqPreset == nil || self.eqPreset != nil)
                    && (p.speakToChat == nil || self.speakToChat != nil)
            }
            guard controlLevel == .full else { throw CommandError.notSupported }
        case .setEqPreset:
            guard await waitForReport({ self.eqPreset != nil }) else { throw CommandError.notSupported }
        case .setSpeakToChat:
            guard await waitForReport({ self.speakToChat != nil }) else { throw CommandError.notSupported }
        case .playOnMac: break
        }
        switch cmd {
        case .setMode(let raw):
            guard let m = ListeningMode(rawValue: raw) else { throw CommandError.notFound }
            setNoiseMode(m)
        case .cycleMode:
            cycleNoiseMode()
        case .setNoiseCancelling(let on):
            setNoiseMode(on ? .noiseCancelling : .ambient)
        case .setAmbientLevel(let l):
            ambientLevel = Double(min(20, max(1, l)))
            setNoiseMode(.ambient)
        case .applyProfile(let id):
            guard let p = ProfileStore.shared.profile(id) else { throw CommandError.notFound }
            ProfileStore.shared.apply(p)
        case .setEqPreset(let raw):
            let preset = EqualizerPreset(number: UInt8(clamping: raw))
            guard eqPresets.contains(preset) else { throw CommandError.notSupported }
            setEqPreset(preset)
        case .setSpeakToChat(let on):
            setSpeakToChat(on)
        case .playOnMac: break          // handled above
        }
    }

    func setLaunchAtLogin(_ on: Bool) {
        loginItemMessage = LoginItem.set(on)
        launchAtLogin = LoginItem.isEnabled || LoginItem.needsApproval
    }

    /// The login item can be removed or allowed in System Settings while the app runs.
    func readLoginItem() {
        let now = LoginItem.shown(LoginItem.status, message: loginItemMessage)
        if launchAtLogin != now.on { launchAtLogin = now.on }
        if loginItemMessage != now.message { loginItemMessage = now.message }
    }

    func setAppearance(_ a: AppAppearance) {
        appearance = a
        a.apply()
    }

    func setBatteryAlerts(_ on: Bool) {
        batteryAlerts = on
        if on { Notifier.requestPermission() }
    }

    /// Every level the headphones or macOS report ends here: the chart on Stats is drawn from what is
    /// recorded, so a new battery path must call this too. Demo levels are never recorded.
    private func batteryUpdated() {
        checkBatteryAlert()
        if let level = battery, !isDemo { batteryHistory?.record(level: level, charging: charging, device: currentAddress) }
    }

    private func checkBatteryAlert() {
        guard let b = battery, !isDemo else { return }
        if charging || b > 25 { lastBatteryAlert = 100; return }
        guard batteryAlerts else { return }
        guard let limit = Self.batteryAlertLimit(level: b, lastAlert: lastBatteryAlert) else { return }
        lastBatteryAlert = limit
        Notifier.post(String(format: L("%@ pili azaldı"), shownDeviceName),
                      String(format: L("Pil seviyesi %%%d. Kulaklığı şarj etmeyi unutmayın."), b),
                      id: "battery-\(limit)")
    }

    /// The lowest limit the level has reached, once each. Going from the top, headphones that connected
    /// at 4% got the 20, 10 and 5% alerts one after another.
    static func batteryAlertLimit(level: Int, lastAlert: Int) -> Int? {
        guard let limit = [5, 10, 20].first(where: { level <= $0 }), limit < lastAlert else { return nil }
        return limit
    }

    // MARK: - macOS volume (CoreAudio, sandbox-safe)

    func readSystemVolume() {
        guard !isDemo else { return }
        let output = AudioDevices.defaultDevice(input: false), v = output.flatMap { SystemVolume.get(device: $0) }
        if outputVolumeFixed != (v == nil) { outputVolumeFixed = v == nil }
        guard let output, let v else { return }
        let volume = Double(v * 100)
        let changed = systemVolume != volume
        if changed { systemVolume = volume }
        rememberVolume(volume, output: output, changed: changed)
    }

    func setSystemVolume(_ v: Double, apply: (Float) -> AudioObjectID? = SystemVolume.setOnDefaultOutput) {
        if isDemo {
            systemVolume = v
            return
        }
        // The user's choice wins over a restore still waiting for macOS to switch the output.
        cancelVolumeRestore()
        volumeRestoreUntil = .distantPast
        volumeSetAt = Date()
        systemVolume = v
        if let output = apply(Float(v / 100)) { rememberVolume(v, output: output, changed: true) }
    }

    // MARK: - Diagnostics

    #if DEBUGPROBE
    /// Test hook: `cmd dump`, `cmd mode ambient`, `cmd profile <name>`, `cmd next-eq`, `cmd play-mac`, `cmd rule-call`.
    private func debugCommand(_ a: [String]) {
        let store = ProfileStore.shared
        switch a.first {
        case "mode": Task { try? await perform(.setMode(a.count > 1 ? a[1] : "off")) }
        case "cycle": cycleNoiseMode()
        case "next-eq": nextEqPreset()
        case "play-mac": playOnMac()
        case "stc": if let s = speakToChat { setSpeakToChat(!s) }
        case "dsee": if let d = dsee { setDsee(!d) }
        case "profile":
            let name = a.dropFirst().joined(separator: " ")
            if let p = store.profiles.first(where: { $0.name == name }) { store.apply(p) } else { log(String(format: L("profil yok: %@"), name)) }
        case "add-rule-call":
            if let p = store.profiles.first(where: { $0.name == L("Görüşme") }) {
                store.rules.append(AutomationRule(trigger: .call, profileID: p.id))
            }
        case "clear-rules": store.rules = []
        case "autopull": store.autoPullAudio = a.count > 1 && a[1] == "on"
        default: break
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { [weak self] in
            MainActor.assumeIsolated { self?.dumpState() }
        }
    }

    private func dumpState() {
        let store = ProfileStore.shared
        let est = batteryEstimate.map { String(format: "%.1fh %@", $0.hours, $0.measured ? "measured" : "rated") } ?? "-"
        log("STATE state=\(state) model=\(model.displayName) mode=\(noiseMode?.rawValue ?? "-") amb=\(Int(ambientLevel)) focus=\(focusOnVoice) eq=\(eqPreset?.title ?? "-") bands=\(eqBands) bass=\(clearBass) stc=\(String(describing: speakToChat)) battery=\(battery ?? -1) L/R/C=\(String(describing: batteryLeft))/\(String(describing: batteryRight))/\(String(describing: batteryCase)) est=\(est)")
        log("STATE devices=\(pairedDevices.map { "\($0.name)[\($0.mac)]\($0.connected ? "c" : "")\($0.playing ? "p" : "")" }) thisMac=\(thisMacInDeviceList?.name ?? "nil") host=\(hostAddress ?? "nil")")
        log("STATE profiles=\(store.profiles.map(\.name)) active=\(store.activeProfileID.flatMap { id in store.profiles.first { $0.id == id }?.name } ?? "-") rules=\(store.rules.map { $0.trigger.title }) activeRules=\(store.activeRuleIDs.count) mic=\(store.micInUse) macOut=\(store.macOutputRunning) autopull=\(store.autoPullAudio)")
        log("STATE hotkeys=\(hotkeys.map { "\($0.key.rawValue):\($0.value.display)" }) errors=\(hotkeyErrors.count) history=\(BatteryHistory.shared.samples.count) today=\(Int(ListeningStats.shared.today.connected))s/\(Int(ListeningStats.shared.today.playing))s")
        log("STATE snapshot=\(String(describing: WidgetSnapshot.load()).prefix(400))")
    }
    #endif

    func log(_ s: String) {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss.SSS"
        let line = "\(f.string(from: Date())) \(s)"
        DiagnosticsLog.shared.step(s)
        logLines.append(line)
        if logLines.count > 400 { logLines.removeFirst(logLines.count - 400) }
        #if DEBUGPROBE
        let url = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Logs/XM5Kontrol-debug.log")
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile(); h.write((line + "\n").data(using: .utf8)!); try? h.close()
        } else {
            try? FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? (line + "\n").write(to: url, atomically: true, encoding: .utf8)
        }
        #endif
    }
}

// MARK: - Adapters

extension HeadphoneController: AdapterHost {
    /// Makes `adapter` the active one (tests use this to inject a generic adapter with fake devices).
    func use(_ adapter: HeadphoneAdapter) {
        if let old = activeAdapter, old !== adapter, let g = old as? MacLayerAdapter { g.deactivate() }
        if adapter.kind.usesMacLayer, adapterKind == .sony {
            closeSony()
            selectedSony = nil
            pendingPlaybackPull = nil
            connectJobs.cancel(.sony)
        }
        if !adapter.kind.usesMacLayer { genericDisconnectNote?.unregister(); genericDisconnectNote = nil }
        let otherHeadphones = activeAdapter.map { $0.identity.address != adapter.identity.address } ?? false
        if (adapter.kind != adapterKind && (adapter.kind.usesMacLayer || adapterKind.usesMacLayer))
            || (adapter.kind.usesMacLayer && otherHeadphones) {
            resetDeviceState()
            model = .unlisted
        }
        activeAdapter = adapter
        adapterKind = adapter.kind
        DiagnosticsLog.shared.remember(name: adapter.identity.name, address: adapter.identity.address)
        capabilities = adapter.capabilities
        brandMatch = automaticBrandMatch(adapter)
            .map { BrandSelection.applying(DeviceSettingsStore.shared[adapter.identity.address].chosenModelID, to: $0) }
    }

    /// From the name, PnP and Fast Pair IDs; the model from the LE Device Information when those leave it open.
    private func automaticBrandMatch(_ adapter: HeadphoneAdapter) -> BrandMatch? {
        let m = BrandCatalog.match(adapter.identity, fastPairModelID: (adapter as? FastPairAdapter)?.modelID)
        guard m?.model == nil, let info = BLEDeviceInfoReader.shared.cachedInfo(address: adapter.identity.address) else { return m }
        return Self.refined(m, deviceInfo: info) ?? m
    }

    /// The LE Device Information names a model of the same brand (or the brand was unknown).
    static func refined(_ current: BrandMatch?, deviceInfo: BLEDeviceInfo) -> BrandMatch? {
        guard current?.model == nil, let m = BrandCatalog.match(deviceInfo: deviceInfo),
              current == nil || current?.brand.id == m.brand.id else { return nil }
        return m
    }

    /// On connect, read verified firmware and use the LE Device Information if the model is unknown.
    func identifyFromDeviceInfo() {
        guard !isDemo, let adapter = activeAdapter, adapterKind.usesMacLayer else { return }
        let name = adapter.identity.name, address = adapter.identity.address
        BLEDeviceInfoReader.shared.read(name: name, address: address) { [weak self, weak adapter] info in
            guard let self, let info, let adapter, self.activeAdapter === adapter, self.state == .connected else { return }
            if let firmware = info.firmware { self.firmware = firmware }
            guard DeviceSettingsStore.shared[address].chosenModelID == nil,
                  let m = Self.refined(self.brandMatch, deviceInfo: info) else { return }
            self.applyDiscoveredBrandMatch(m)
            self.log(String(format: L("Model Bluetooth LE cihaz bilgisinden tanındı: %@"), m.title))
        }
    }

    /// The user picked the model among those that share the Bluetooth name (nil: back to automatic).
    func chooseModel(_ id: String?) {
        guard let adapter = activeAdapter else { return }
        if currentDeviceSettings.chosenModelID != id { updateDeviceSettings { $0.chosenModelID = id } }
        let auto = automaticBrandMatch(adapter)
        brandMatch = auto.map { BrandSelection.applying(id, to: $0) }
    }

    func applyDiscoveredBrandMatch(_ match: BrandMatch) {
        brandMatch = match
        showBrandWelcome(for: match)
    }

    private static let lastGenericKey = "lastGenericDevice"

    var macHandoffEnabled: Bool { MacHandoff.isEnabled }

    func setMacHandoff(_ on: Bool) {
        objectWillChange.send()
        MacHandoff.isEnabled = on
        macHandoff.update()
        log(on ? L("Mac'ler arası otomatik geçiş açık (deneysel)") : L("Mac'ler arası otomatik geçiş kapalı"))
    }

    /// What the handoff may do now. Sony sessions, the demo, a hand disconnect, pending connections
    /// and headphones that macOS switches itself (AirPods, Beats) are left alone.
    func handoffStatus() -> MacHandoff.Status {
        guard !isDemo, !userDisconnected, adapterKind.usesMacLayer, genericAdapter != nil,
              !connectJobs.isPending(.sony), !connectJobs.isPending(.generic),
              // AirPods and Beats with Apple's automatic switching: macOS moves them between Macs already.
              brandMatch?.behavior.macOSManagesSwitching != true else { return .notApplicable }
        switch state {
        case .connected:
            let busy = AudioDevices.isRunning(AudioDevices.defaultDevice(input: false))
                || AudioDevices.isRunning(AudioDevices.defaultDevice(input: true))
            return .connected(busy: busy)
        case .disconnected: return .free
        default: return .notApplicable
        }
    }

    /// Idle Mac: lets the headphones go so another Mac in use can take them (not a hand disconnect).
    private func releaseForOtherMac() {
        guard let g = genericAdapter else { return }
        log(String(format: L("Mac'ler arası geçiş: Mac boşta, %@ bırakıldı"), g.identity.name))
        handoffReleased = true
        g.disconnect()
        state = .disconnected(L("Mac boştayken kulaklık başka bir Mac için bırakıldı. Bu Mac'i kullanınca yeniden bağlanır."))
    }

    private var lastGenericDevice: IOBluetoothDevice? {
        guard let a = UserDefaults.standard.string(forKey: Self.lastGenericKey) else { return nil }
        return audioDevices.first { $0.address == a && Self.isGenericAudio($0) }
    }

    fileprivate func selectGeneric(_ device: IOBluetoothDevice) {
        let identity = device.identity
        // Same headphones, same adapter (the experimental switch may have changed which one fits).
        if let g = genericAdapter, g.identity.address == device.address,
           g.kind == AdapterRegistry.macLayerKind(for: identity) {
            // Often selected while it was away: ask for the notice again now that there is a connection.
            if device.isConnected() { watchDisconnect(of: device) }
            return
        }
        let adapter = AdapterRegistry.makeMacLayerAdapter(device: device, identity: identity, host: self)
        adapter.connectTimeoutOverride = DeviceSettingsStore.shared[identity.address].learnedConnectTimeout
        use(adapter)
        deviceName = device.displayName
        UserDefaults.standard.set(identity.address, forKey: Self.lastGenericKey)
        watchDisconnect(of: device)
        if adapter.kind == .generic {
            log(String(format: L("Genel Bluetooth adaptörü: %@ (temel kontroller)"), device.displayName))
        } else {
            log(String(format: L("Deneysel %@ adaptörü: %@ (temel kontroller + salt okunur durum, donanımda test edilmedi)"), adapter.kind.rawValue, device.displayName))
        }
    }

    private func watchDisconnect(of device: IOBluetoothDevice) {
        genericDisconnectNote?.unregister()
        genericDisconnectNote = device.register(forDisconnectNotification: observer,
                                                selector: #selector(BluetoothObserver.deviceDisconnected(_:device:)))
    }

    fileprivate func bluetoothGenericConnected(_ device: IOBluetoothDevice) {
        refreshDeviceList()
        guard Self.isGenericAudio(device) else { return }
        genericHeadsetAppeared(name: device.displayName, sameAsSelected: genericAdapter?.identity.address == device.address) { [weak self] in
            guard device.isConnected() else { return }
            self?.connect(device)
        }
    }

    /// Other headphones never interrupt a Sony session or a pending Sony reconnect;
    /// they replace a disconnected selection.
    func genericHeadsetAppeared(name: String, sameAsSelected: Bool, connect: @escaping @MainActor () -> Void) {
        DiagnosticsLog.shared.remember(name: name, address: nil)        // masked in a shared report
        guard sameAsSelected || (state != .connected && state != .connecting) else { return }
        guard connectJobs.schedule(.generic, after: 1.5, connect) else {
            log(String(format: L("Bluetooth bağlantısı algılandı: %@ (bekleyen Sony bağlantısı korunuyor)"), name))
            return
        }
        log(String(format: L("Bluetooth bağlantısı algılandı: %@"), name))
    }

    fileprivate func bluetoothDeviceDisconnected(_ device: IOBluetoothDevice) {
        guard let g = genericAdapter, g.identity.address == device.address else { return }
        if state == .connected && !userDisconnected && !handoffReleased { macHandoff.connectionLost() }
        handoffReleased = false
        g.connectionLost()
    }

    func adapter(_ adapter: HeadphoneAdapter, didChange state: ConnectionState) {
        guard adapter === activeAdapter else { return }
        if state == .connected {
            deviceName = adapter.identity.name.isEmpty ? deviceName : adapter.identity.name
            userDisconnected = false                    // also after an automatic switch back from the phone
            if !isDemo { ReviewPrompt.shared.switchLanded() }   // only counts after an automatic switch started
        }
        if case .disconnected = state { battery = nil; batteryLeft = nil; batteryRight = nil; batteryCase = nil }
        self.state = state
    }

    func adapter(_ adapter: HeadphoneAdapter, didUpdateBattery levels: BatteryLevels) {
        guard adapter === activeAdapter else { return }
        // A brand channel that ends after the connection falls back to macOS's last number: that one is old.
        guard state == .connected || levels.isEmpty else { return }
        battery = levels.overall
        batteryLeft = levels.left
        batteryRight = levels.right
        batteryCase = levels.caseLevel
        charging = false
        batteryUpdated()
    }

    func adapterLog(_ line: String) {
        log(line)
        if line.contains("⚠︎") { DiagnosticsLog.shared.error(adapterKind, code: "ADAPTER", detail: line) }
        // Brand adapters log every reply: the brand screen shows what they read.
        if adapterKind.isBrandAdapter { objectWillChange.send() }
        // Fast Pair sends its model ID after connecting: it can name the exact model.
        if let fp = activeAdapter as? FastPairAdapter, fp.modelID != nil,
           let m = Self.resolvedFastPairMatch(current: brandMatch, identity: fp.identity, modelID: fp.modelID,
                                              chosenModelID: DeviceSettingsStore.shared[fp.identity.address].chosenModelID) {
            applyDiscoveredBrandMatch(m)
        }
    }

    static func resolvedFastPairMatch(current: BrandMatch?, identity: DeviceIdentity, modelID: String?,
                                      chosenModelID: String?, in brands: [BrandProfile] = BrandCatalog.brands) -> BrandMatch? {
        guard chosenModelID == nil, current?.isUserChoice != true,
              let match = BrandCatalog.match(identity, fastPairModelID: modelID, in: brands), match != current,
              case .fastPairModel = match.reason else { return nil }
        return match
    }
}

/// IOBluetooth connect notifications need an @objc target.
final class BluetoothObserver: NSObject {
    static weak var controller: HeadphoneController?
    @objc func deviceConnected(_ note: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        Self.onMain {
            LinkSettling.cameUp(device.address)
            Self.controller?.bluetoothDeviceConnected(device)
        }
    }
    @objc func deviceDisconnected(_ note: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        Self.onMain { Self.controller?.bluetoothDeviceDisconnected(device) }
    }

    /// IOBluetooth can post these off the main thread (seen right after wake from sleep), where
    /// `assumeIsolated` traps (1.1 (2) crash `_dispatch_assert_queue_fail`). Hop to main then.
    static func onMain(_ body: @escaping @MainActor () -> Void) {
        if Thread.isMainThread {
            MainActor.assumeIsolated { body() }
        } else {
            DispatchQueue.main.async { MainActor.assumeIsolated { body() } }
        }
    }
}

// MARK: - Sony control session

extension HeadphoneController {
    private static func isSupported(_ device: IOBluetoothDevice) -> Bool {
        AdapterRegistry.kind(for: device.identity) == .sony
    }

    func connectSony(_ device: IOBluetoothDevice, renewing: Bool = false) {
        guard Self.isSupported(device) else {
            if Self.isGenericAudio(device) { connect(device) }
            return
        }
        guard adapterKind != .sony || selectedSony?.address != device.address || state != .connecting else { return }
        if isDemo { leaveDemo(); readSystemVolume() }
        connectJobs.cancelAll()
        closeSony()
        userDisconnected = false
        if selectedSony?.address != device.address { pendingPlaybackPull = nil }
        selectedSony = device
        DiagnosticsLog.shared.remember(name: device.identity.name, address: device.identity.address)
        prepareSony(identity: device.identity, device: device)
        log(String(format: L("Sony bağlantısı açılıyor: %@"), device.displayName))
        if renewing {
            startSonyPageTimer(RFCOMMLink.renewalLimit + Self.pageTimeout)
        } else if !device.isConnected() {
            startSonyPageTimer()
        }
        link.connect(to: device, renewing: renewing)
    }

    func prepareSony(identity: DeviceIdentity, device: BluetoothDeviceHandle? = nil) {
        userDisconnected = false
        resetDeviceState()
        use(SonyHeadsetAdapter(device: device, identity: identity, controller: self))
        deviceName = identity.name.isEmpty ? L("Kulaklık") : identity.name
        model = SonyModel.identify(identity.name)
        sonyFeatures = SonyFeatures(namesSlots: !model.verifiedOnHardware)
        eqPresets = model == .wh1000xm6 ? EqualizerPreset.xm6Defaults : EqualizerPreset.xm5Defaults
        state = .connecting
        startSonyHandshakeTimer()
    }

    /// Every attempt ends: connected, or disconnected with a reason after 8 s at the latest.
    private func startSonyHandshakeTimer() {
        cancelSonyHandshake?()
        cancelSonyHandshake = sonyLane.startTimer(8) { [weak self] in
            guard let self, self.state == .connecting else { return }
            self.cancelSonyHandshake = nil
            self.log(L("Sony el sıkışması 8 sn içinde tamamlanmadı"))
            self.sonyTransportStalled()
        }
    }

    /// Headphones that macOS still has to find get this long before the attempt ends.
    static let pageTimeout: TimeInterval = 15

    /// While macOS looks for the headphones there is no handshake to wait for: its 8 s start once they answer.
    private func startSonyPageTimer(_ limit: TimeInterval = HeadphoneController.pageTimeout) {
        cancelSonyHandshake?()
        cancelSonyHandshake = sonyLane.startTimer(limit) { [weak self] in
            guard let self, self.state == .connecting else { return }
            self.cancelSonyHandshake = nil
            self.link.pageTimedOut()
        }
    }

    static let sonyInitRequest = SonyRequest([0, 0])

    /// 5 s after a dropped session or the first failed handshake, then 15 s and 45 s; nil = stop.
    static func sonyReconnectDelay(afterFailedHandshakes failures: Int) -> TimeInterval? {
        guard failures <= sonyReconnectDelays.count else { return nil }
        return sonyReconnectDelays[max(0, failures - 1)]
    }

    /// The opening request is repeated while the headphone acknowledges but does not answer it.
    private func startSonyInitRetries() {
        cancelSonyInitRetries.forEach { $0() }
        cancelSonyInitRetries = [3, 6].map { delay in
            sonyLane.startTimer(delay) { [weak self] in
                guard let self, self.state == .connecting, self.sonyAwaitingInit else { return }
                self.log(L("Sony el sıkışması yanıtsız, yeniden deneniyor"))
                self.sonyLane.enqueue([Self.sonyInitRequest])
            }
        }
    }

    func disconnectSony() {
        userDisconnected = true
        pendingPlaybackPull = nil
        connectJobs.cancelAll()
        closeSony()
        resetDeviceState()
        state = .disconnected(L("Bağlantı kesildi."))
    }

    func sonyHeadsetAppeared(name: String, connect: @escaping @MainActor () -> Void) {
        DiagnosticsLog.shared.remember(name: name, address: nil)
        guard !isDemo, !staysDisconnected else { return }
        guard adapterKind != .sony || (state != .connected && state != .connecting) else { return }
        sonyFailedHandshakes = 0
        log(String(format: L("Sony Bluetooth bağlantısı algılandı: %@"), name))
        connectJobs.schedule(.sony, after: 2.5) { [weak self] in
            guard let self, !self.isDemo, !self.staysDisconnected else { return }
            guard self.adapterKind != .sony || (self.state != .connected && self.state != .connecting) else { return }
            connect()
        }
    }

    func scheduleSonyReconnect(after delay: TimeInterval = 5,
                               stillConnected: @escaping @MainActor () -> Bool,
                               connect: @escaping @MainActor () -> Void) {
        connectJobs.schedule(.sony, after: delay) { [weak self] in
            guard let self, !self.isDemo, !self.userDisconnected, self.adapterKind == .sony,
                  case .disconnected = self.state, stillConnected() else { return }
            connect()
        }
    }

    private func recoverSonyAfterWake() {
        guard adapterKind == .sony, !isDemo, !staysDisconnected else { return }
        refreshDeviceList()
        sonyFailedHandshakes = 0
        if selectedSony != nil { invalidateSonyAfterWake() }
        if let device = sonyDevices.first(where: { $0.address == selectedSony?.address && $0.isConnected() })
            ?? sonyDevices.first(where: { $0.isConnected() }) {
            sonyHeadsetAppeared(name: device.displayName) { [weak self] in
                guard device.isConnected() else { return }
                self?.connectSony(device)
            }
        }
    }

    func invalidateSonyAfterWake() {
        guard adapterKind == .sony, !isDemo, !userDisconnected,
              state == .connected || state == .connecting else { return }
        // The RFCOMM object can still report open after the computer wakes.
        link.close()
        sonyTransportEnded(nil)
    }

    private func resetSonyConversation() {
        cancelSonyHandshake?()
        cancelSonyHandshake = nil
        cancelSonyInitRetries.forEach { $0() }
        cancelSonyInitRetries = []
        sonyAwaitingInit = false
        cancelSonyBatteryRetries.forEach { $0() }
        cancelSonyBatteryRetries = []
        cancelMacSlotCheck?()
        cancelMacSlotCheck = nil
        if pendingPlaybackPull != nil { pendingPlaybackPull = .awaitingDeviceList }
        sonyParser = SonyFrameParser()
        sonyFeatures = SonyFeatures(namesSlots: !model.verifiedOnHardware)
        sonyLane.reset()
    }

    private func closeSony() {
        resetSonyConversation()
        link.close()
    }

    private func sonyTransportStalled() {
        guard adapterKind == .sony, !isDemo, state == .connected || state == .connecting else { return }
        link.close()
        sonyTransportEnded(L("Kulaklık kontrol kanalı yanıt vermedi."))
    }

    /// The headphones are off or out of range. Not a failed handshake, and nothing to repeat: they are
    /// picked up when they connect to the Mac.
    private func sonyUnreachable() {
        guard state == .connecting else { return }
        resetSonyConversation()
        resetDeviceState()
        let reason = L("Kulaklığa bağlanılamadı. Açık ve yakında olduğundan emin olun.")
        DiagnosticsLog.shared.error(.sony, code: "LINK", detail: reason)
        state = .disconnected(reason)
    }

    private func sonyTransportEnded(_ reason: String?) {
        let failedHandshake = state == .connecting
        resetSonyConversation()
        resetDeviceState()
        if let activeAdapter { capabilities = activeAdapter.capabilities }
        log(L("Sony kontrol kanalı kapandı") + (reason.map { ": \($0)" } ?? ""))
        sonyFailedHandshakes = failedHandshake ? sonyFailedHandshakes + 1 : 0
        let delay = Self.sonyReconnectDelay(afterFailedHandshakes: sonyFailedHandshakes)
        let givingUp = delay == nil
        if !userDisconnected {
            state = .disconnected(givingUp
                ? L("Kulaklık kontrol kanalına ulaşılamadı. Telefonda Sony uygulaması açıksa kapatıp Bağlan'a tekrar basın.")
                : reason ?? L("Kulaklık bağlantısı kesildi."))
        }
        guard !userDisconnected else { return }
        guard let delay else {
            cancelPlaybackPull()
            log(L("Otomatik yeniden bağlanma durduruldu (art arda başarısız el sıkışma)"))
            return
        }
        guard let device = selectedSony else { return }
        scheduleSonyReconnect(after: delay, stillConnected: { device.isConnected() }) { [weak self] in
            self?.connectSony(device)
        }
    }

    func handle(_ event: RFCOMMLink.Event) {
        guard adapterKind == .sony, !isDemo else { return }
        switch event {
        case .linkUp:
            guard state == .connecting else { return }
            startSonyHandshakeTimer()
        case .unreachable:
            sonyUnreachable()
        case .opened:
            guard state == .connecting else { return }
            sonyAwaitingInit = true
            sonyLane.enqueue([Self.sonyInitRequest])
            startSonyInitRetries()
        case .closed(let reason):
            if let reason, reason != L("Kulaklık bağlantısı kesildi.") {
                DiagnosticsLog.shared.error(.sony, code: "LINK", detail: reason)
            }
            sonyTransportEnded(reason)
        case .data(let bytes):
            guard state == .connecting || state == .connected else { return }
            for result in sonyParser.consume(bytes) {
                guard state == .connecting || state == .connected else { break }
                switch result {
                case .success(let frame):
                    // One RX event per frame (encoded() gives back the wire bytes, escapes included).
                    if let wire = frame.encoded() { DiagnosticsLog.shared.received(wire, kind: .sony) }
                    receiveSony(frame)
                case .failure:
                    DiagnosticsLog.shared.error(.sony, code: "DECODE", detail: L("Çözülemeyen Sony çerçevesi"))
                    log(L("Çözülemeyen Sony çerçevesi"))
                }
            }
        case .log(let line):
            log(line)
        }
    }

    private func writeSony(_ frame: SonyFrame) -> Bool {
        guard let bytes = frame.encoded() else { return false }
        #if DEBUGPROBE
        log("Sony TX \(bytes.hex)")
        #endif
        if frame.kind != .ack { sonyTap?(.sent(frame.payload)) }
        return link.write(bytes)
    }

    private func receiveSony(_ frame: SonyFrame) {
        if frame.kind == .ack {
            guard frame.payload.isEmpty else { return }
            sonyLane.acknowledge(nextSequence: frame.sequence)
            return
        }
        guard writeSony(SonyFrame(kind: .ack, sequence: 1 - frame.sequence, payload: [])) else {
            sonyTransportStalled()
            return
        }
        let isInitialization = frame.kind == .primary && frame.payload.first == 0x01
        guard isInitialization == (state == .connecting) else { return }
        guard let update = sonyFeatures.read(frame) else { return }
        if state == .connecting, case .initialized = update {
            cancelSonyHandshake?()
            cancelSonyHandshake = nil
            cancelSonyInitRetries.forEach { $0() }
            cancelSonyInitRetries = []
            sonyAwaitingInit = false
            sonyFailedHandshakes = 0
            state = .connected
            requestAll()
            startSonyBatteryRetries()
            readSystemVolume()
        } else if state == .connected {
            applySony(update)
            sonyTap?(.reported(update))
        }
    }

    private func reportSony(_ capability: HeadphoneCapabilities) {
        let expanded = capabilities.union(capability)
        if capabilities != expanded { capabilities = expanded }
    }

    /// Older models (protocol v1, e.g. WH-1000XM3) answer the capacity and pairing reads without being
    /// able to list their devices, which left a Devices tab that could do nothing. For them only a
    /// real device list or a multipoint answer shows the tab.
    private func reportSonyDeviceManagement() {
        if sonyFeatures.version != .v1 { reportSony(.multipoint) }
    }

    private func applySony(_ update: SonyUpdate) {
        switch update {
        case .initialized: break
        case .firmware(let value):
            firmware = value
            reportSony(.firmware)
        case .battery(let value, let plugged):
            battery = value
            charging = plugged
            batteryUpdated()
        case .earbuds(let left, let right, let plugged):
            batteryLeft = left
            batteryRight = right
            battery = [left, right].compactMap { $0 }.min()
            charging = plugged
            batteryUpdated()
        case .caseBattery(let value):
            batteryCase = value
        case .codec(let value):
            codec = value
        case .ambient(let mode, let level, let focus, let automatic):
            noiseMode = mode
            // A report about an earlier position must not move the slider under the finger.
            if let level, !ambientDragging { ambientLevel = Double(level) }
            focusOnVoice = focus
            autoAmbient = automatic
            reportSony([.noiseControl, .ambientLevel])
        case .equalizerCapabilities(let presets, let count, let midpoint):
            if !presets.isEmpty {
                let ids = presets.contains(0) ? presets : [0] + presets
                eqPresets = ids.reduce(into: []) { list, id in
                    let preset = EqualizerPreset(number: id)
                    if !list.contains(preset) { list.append(preset) }
                }
            }
            if count == 6 || count == 10, eqPreset == nil {
                eqHasClearBass = count == 6
                eqBands = Array(repeating: 0, count: count == 6 ? 5 : 10)
            }
            if let midpoint { eqRange = Double(midpoint) }
        case .equalizer(let id, let bass, let bands):
            let preset = EqualizerPreset(number: id)
            if !eqPresets.contains(preset) { eqPresets.append(preset) }
            eqPreset = preset
            if !bands.isEmpty {
                eqBands = bands.map(Double.init)
                eqHasClearBass = bass != nil
                if let bass { clearBass = Double(bass) }
                if bass != nil { eqRange = 10 }
                if bands.count == 10, eqRange == 10 { eqRange = 6 }
            }
            reportSony(.equalizer)
        case .pauseWhenTakenOff(let value):
            pauseWhenTakenOff = value
            reportSony(.deviceSettings)
        case .voiceAssistant(let value):
            voiceAssistant = value
            reportSony(.buttons)
        case .speakToChat(let value):
            speakToChat = value
            reportSony(.speakToChat)
        case .quickAccess(let double, let triple):
            quickAccessDouble = double
            quickAccessTriple = triple
            reportSony(.buttons)
        case .speakSettings(let sensitivity, let timeout):
            stcSensitivity = sensitivity
            stcTimeout = timeout
        case .ncButton(let value):
            ncButtonMode = value
            reportSony(.buttons)
        case .autoPowerOff(let value):
            autoPowerOff = value
            reportSony(.deviceSettings)
        case .touchPanel(let value):
            touchPanel = value
            reportSony(.buttons)
        case .multipoint(let value):
            multipoint = value
            reportSony(.multipoint)
        case .sidetone(let value):
            sidetone = value
            reportSony(.deviceSettings)
        case .customButton(let value):
            customButton = value
            reportSony(.buttons)
        case .dsee(let value):
            dsee = value
            reportSony(.soundQuality)
        case .preferSoundQuality(let value):
            preferSoundQuality = value
            reportSony(.soundQuality)
        case .voiceGuidance(let value):
            voiceGuidance = value
            reportSony(.deviceSettings)
        case .capacity(let value):
            maxConnectedDevices = value
            reportSonyDeviceManagement()
        case .pairingMode(let value):
            pairingMode = value
            reportSonyDeviceManagement()
        case .autoSourceSwitch(let value):
            autoSourceSwitch = value
            reportSony(.autoSwitch)
        case .pairedDevices(let devices, let notification):
            if notification, devices.first(where: \.playing)?.mac != pairedDevices.first(where: \.playing)?.mac {
                lastSourceChange = Date()
            }
            pairedDevices = devices
            if devices.isEmpty { reportSonyDeviceManagement() } else { reportSony(.multipoint) }
            if ReviewPrompt.shared.isPending, thisMacInDeviceList?.playing == true { ReviewPrompt.shared.switchLanded() }
            continueSonyPlaybackPull()
        case .sourceResult(let code, let address):
            if code == 0 {
                pairedDevices = pairedDevices.map {
                    PairedDevice(mac: $0.mac, name: $0.name, connected: $0.connected, playing: $0.mac == address)
                }
                lastSourceChange = Date()
                if ReviewPrompt.shared.isPending, thisMacInDeviceList?.playing == true { ReviewPrompt.shared.switchLanded() }
            } else {
                log(String(format: L("Sony kaynak değişimi başarısız: %@"), "\(code)"))
            }
            refreshPairedDevices()
        }
    }

    func requestAll() {
        guard canSendSony, !isDemo else { return }
        sonyLane.enqueue(sonyFeatures.initialReads(earbuds: model.form == .inEar))
    }

    func refreshSonyBattery() {
        guard canSendSony, !isDemo else { return }
        sonyLane.enqueue(sonyFeatures.batteryReads(earbuds: model.form == .inEar))
    }

    /// The lane sends each read once, and an acknowledged read can still go unanswered. Without this
    /// the battery stayed empty until the next one-minute refresh.
    private func startSonyBatteryRetries() {
        cancelSonyBatteryRetries.forEach { $0() }
        cancelSonyBatteryRetries = Self.sonyBatteryRetryDelays.map { delay in
            sonyLane.startTimer(delay) { [weak self] in
                guard let self, self.battery == nil else { return }
                self.refreshSonyBattery()
            }
        }
    }

    var canSendSony: Bool { adapterKind == .sony && state == .connected }

    var sonyProtocol: SonyVersion { sonyFeatures.version }

    /// Runs the TestFlight hardware self-test and copies its report to the clipboard.
    func runHardwareSelfTest() {
        guard showsExperimental, !selfTestRunning else { return }
        selfTestRunning = true
        selfTestMessage = nil
        Task { [weak self] in
            guard let self else { return }
            let report = await HardwareSelfTest(self).run()
            HardwareSelfTest.copy(report.text)
            self.log("Self-test \(report.passed)/\(report.steps.count) OK")
            self.selfTestMessage = String(format: L("Rapor panoya kopyalandı (%d/%d OK). TestFlight geri bildirimine yapıştırın."),
                                          report.passed, report.steps.count)
            self.selfTestRunning = false
        }
    }

    /// Asks the headphone to report the current value of a setting (answered through `sonyTap`).
    func readBackSony(_ setting: SonyReadBack) {
        guard canSendSony, !isDemo else { return }
        sonyLane.enqueue([sonyFeatures.readBack(setting)])
    }

    private func writeSetting(_ setting: SonyWrite) {
        guard canSendSony, !isDemo else { return }
        sonyLane.enqueue(sonyFeatures.requests(for: setting))
    }

    func setNoiseMode(_ mode: ListeningMode) {
        guard canSendSony else { return }
        noiseMode = mode
        sendAmbient()
    }

    /// The mode changed while the slider was held: no "released" follows.
    func ambientSliderGone() { ambientDragging = false }

    func ambientSliderEditing(_ editing: Bool) {
        ambientDragging = editing
        if !editing { sendAmbient() }
    }

    func sendAmbient() {
        guard let noiseMode else { return }
        writeSetting(.ambient(noiseMode, Int(ambientLevel), focusOnVoice))
    }

    func setAutoAmbient(_ value: Bool) {
        guard canSendSony, let noiseMode else { return }
        autoAmbient = value
        writeSetting(.autoAmbient(value, noiseMode, Int(ambientLevel), focusOnVoice))
    }

    func setEqPreset(_ preset: EqualizerPreset) {
        guard canSendSony else { return }
        eqPreset = preset
        writeSetting(.selectEqualizer(preset.number))
    }

    func sendCustomEq() {
        guard canSendSony else { return }
        let preset = eqPreset.flatMap { $0.isEditable ? $0 : nil } ?? .manual
        eqPreset = preset
        let values = (eqHasClearBass ? [clearBass] : []) + eqBands
        writeSetting(.customEqualizer(preset.number, values.map { Int($0.rounded()) }))
    }

    func resetCustomEq() {
        guard canSendSony else { return }
        clearBass = 0
        eqBands = eqBands.map { _ in 0 }
        sendCustomEq()
    }

    func setSpeakToChat(_ value: Bool) { setSony(\.speakToChat, value, .speakToChat(value)) }
    func setDsee(_ value: Bool) { setSony(\.dsee, value, .dsee(value)) }
    func setPreferSoundQuality(_ value: Bool) { setSony(\.preferSoundQuality, value, .preferSoundQuality(value)) }
    /// The switch to show: nil when the headphones have none or do not keep the change.
    var touchPanelSwitch: Bool? { model.keepsTouchPanelSetting ? touchPanel : nil }
    func setTouchPanel(_ value: Bool) { setSony(\.touchPanel, value, .touchPanel(value)) }
    func setNcButtonMode(_ value: ListeningButtonCycle) { setSony(\.ncButtonMode, value, .ncButton(value)) }
    func setCustomButton(_ value: LegacyButtonAssignment) { setSony(\.customButton, value, .customButton(value)) }
    func setVoiceAssistant(_ value: AssistantChoice) { setSony(\.voiceAssistant, value, .voiceAssistant(value)) }
    func setPauseWhenTakenOff(_ value: Bool) { setSony(\.pauseWhenTakenOff, value, .pauseWhenTakenOff(value)) }
    func setAutoPowerOff(_ value: RemovalShutdown) { setSony(\.autoPowerOff, value, .autoPowerOff(value)) }
    func setVoiceGuidance(_ value: Bool) { setSony(\.voiceGuidance, value, .voiceGuidance(value)) }
    func setMultipoint(_ value: Bool) { setSony(\.multipoint, value, .multipoint(value)) }
    func setSidetone(_ value: Bool) { setSony(\.sidetone, value, .sidetone(value)) }
    func setPairingMode(_ value: Bool) { setSony(\.pairingMode, value, .pairingMode(value)) }
    func setAutoSourceSwitch(_ value: Bool) { setSony(\.autoSourceSwitch, value, .autoSourceSwitch(value)) }

    private func setSony<Value>(_ path: ReferenceWritableKeyPath<HeadphoneController, Value?>,
                                _ value: Value, _ write: SonyWrite) {
        guard canSendSony else { return }
        self[keyPath: path] = value
        writeSetting(write)
    }

    func sendStcConfig() { writeSetting(.speakSettings(stcSensitivity, stcTimeout)) }
    func sendQuickAccess() { writeSetting(.quickAccess(quickAccessDouble, quickAccessTriple)) }
    func powerOff() { writeSetting(.powerOff) }
    func refreshPairedDevices() { writeSetting(.refreshDevices) }
    func connectDevice(_ device: PairedDevice) {
        if isDemo { showInDemo(device, connected: true) } else { writeSetting(.connectSource(device.mac)) }
    }
    func disconnectDevice(_ device: PairedDevice) {
        if isDemo { showInDemo(device, connected: false) } else { writeSetting(.disconnectSource(device.mac)) }
    }
    func unpairDevice(_ device: PairedDevice) {
        if isDemo { pairedDevices.removeAll { $0.mac == device.mac } } else { writeSetting(.forgetSource(device.mac)) }
    }

    private func showInDemo(_ device: PairedDevice, connected: Bool) {
        pairedDevices = pairedDevices.map {
            $0.mac == device.mac ? PairedDevice(mac: $0.mac, name: $0.name, connected: connected, playing: connected && $0.playing) : $0
        }
    }

    func switchPlayback(to device: PairedDevice) {
        if isDemo {
            pairedDevices = pairedDevices.map {
                PairedDevice(mac: $0.mac, name: $0.name, connected: $0.connected || $0.mac == device.mac, playing: $0.mac == device.mac)
            }
            return
        }
        writeSetting(.switchSource(device.mac))
    }

    func playOnMacSony() {
        guard !isDemo else { return }
        playbackPullRequestedAt = Date()
        if canSendSony {
            if case .confirmingMacSlot = pendingPlaybackPull { return }
            pendingPlaybackPull = .awaitingDeviceList
            if thisMacInDeviceList == nil {
                refreshPairedDevices()
            } else {
                continueSonyPlaybackPull()
            }
            return
        }
        guard let device = selectedSony ?? sonyDevices.first else { return }
        if state != .connecting { connectSony(device) }
        if state == .connecting { pendingPlaybackPull = .awaitingDeviceList }
    }

    /// Given up, too old, or the headphones were handed to the phone meanwhile.
    func cancelPlaybackPull() {
        cancelMacSlotCheck?()
        cancelMacSlotCheck = nil
        pendingPlaybackPull = nil
    }

    private func continueSonyPlaybackPull() {
        guard let pendingPlaybackPull, let mac = thisMacInDeviceList else { return }
        guard Date().timeIntervalSince(playbackPullRequestedAt) < Self.playbackPullLifetime else { return cancelPlaybackPull() }
        if mac.connected {
            cancelMacSlotCheck?()
            cancelMacSlotCheck = nil
            self.pendingPlaybackPull = nil
            if !mac.playing { switchPlayback(to: mac) }
        } else if case .awaitingDeviceList = pendingPlaybackPull {
            self.pendingPlaybackPull = .confirmingMacSlot(pollsRemaining: 8)
            connectDevice(mac)
            refreshPairedDevices()
            scheduleMacSlotCheck()
        }
    }

    /// The initial list can arrive before the Mac joins. Allow time for the slot to appear even
    /// when the headphones never send a list notification.
    private func scheduleMacSlotCheck() {
        guard canSendSony, case .confirmingMacSlot = pendingPlaybackPull else { return }
        cancelMacSlotCheck = sonyLane.startTimer(1) { [weak self] in
            guard let self, self.canSendSony,
                  case .confirmingMacSlot(let remaining) = self.pendingPlaybackPull else { return }
            self.cancelMacSlotCheck = nil
            guard remaining > 0 else {
                self.pendingPlaybackPull = nil
                self.log(L("Mac ses yuvası doğrulanamadı."))
                return
            }
            self.pendingPlaybackPull = .confirmingMacSlot(pollsRemaining: remaining - 1)
            self.refreshPairedDevices()
            self.scheduleMacSlotCheck()
        }
    }
}
