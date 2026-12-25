import Foundation
@preconcurrency import IOBluetooth

/// Opens the control service advertised by an already-paired headset.
final class RFCOMMLink: NSObject {
    enum Event {
        /// The Bluetooth connection is up and the control channel comes next: once when the headphones
        /// answered the page, and again when macOS had its time to set up their sound.
        case linkUp
        /// The headphones did not answer the page (off, out of range).
        case unreachable
        case opened
        case closed(String?)
        case data([UInt8])
        case log(String)
    }

    private let services: [IOBluetoothSDPUUID]
    /// For headphones whose control record has no known service UUID: record names in order of
    /// preference, nil = a record without a name. Empty: the service UUIDs decide.
    private let recordNames: [String?]
    private let label: String
    private var attempt: RFCOMMAttempt?
    private var channel: IOBluetoothRFCOMMChannel?
    private var disconnectNotification: IOBluetoothUserNotification?
    private var waitingForSDP = false
    private var opened = false

    var onEvent: ((Event) -> Void)?
    var writeOverride: (([UInt8]) -> Bool)?
    /// Which protocol the frames belong to, for the diagnostics report.
    var protocolKind: AdapterKind = .sony
    private(set) var device: IOBluetoothDevice?
    private(set) var session = 0
    private(set) var openAttempts = 0
    /// macOS is looking for the headphones, or first ends their old connection; nothing waits for it.
    private(set) var isPaging = false
    /// The old connection is on its way out: its end is what `connect(to:renewing:)` waits for.
    private var isEndingOldConnection = false
    private var cancelRenewal: (() -> Void)?
    /// macOS answers a request to disconnect at once, but the headphones went 0.6 s later, and once only
    /// after a second request (WH-1000XM5, 25 December 2026).
    static let disconnectTime: TimeInterval = 4
    static let disconnectTries = 2
    /// Between the end of the old connection and the page for the new one; 2 s worked with the WH-1000XM5.
    static let pageGap: TimeInterval = 2
    /// The longest time before the page of a renewed connection starts.
    static let renewalLimit = disconnectTime * Double(disconnectTries) + pageGap
    /// The headphones have just connected; the control channel waits until macOS is done with them.
    var isSettling: Bool { cancelSettling != nil }
    private var cancelSettling: (() -> Void)?
    /// Tests swap in a manual clock.
    var startTimer: AutoConnectJobs.StartTimer = { AutoConnectJobs.runLoopTimer($0, $1) }
    /// macOS has a request for the control channel and has not said yet how it ended.
    private var awaitingChannel = false
    /// The request that never got an answer. macOS refuses all others until the headphones disconnect.
    private var lostRequest: (address: String, at: Date)?

    init(serviceUUIDs: [String] = SonyControlService.preference, label: String = "Sony", recordNames: [String?] = []) {
        self.recordNames = recordNames
        self.services = serviceUUIDs.compactMap { value -> IOBluetoothSDPUUID? in
            guard var bytes = UUID(uuidString: value)?.uuid else { return nil }
            return withUnsafeMutableBytes(of: &bytes) {
                IOBluetoothSDPUUID(bytes: $0.baseAddress!, length: $0.count)
            }
        }
        self.label = label
        super.init()
    }

    var isOpen: Bool { writeOverride != nil || (channel?.isOpen() ?? false) }

    /// Only a new Bluetooth connection helps: the last request for the control channel was never answered
    /// and the headphones have stayed connected since.
    func needsNewConnection(to device: IOBluetoothDevice) -> Bool {
        guard let lost = lostRequest, lost.address == LinkSettling.key(device), device.isConnected() else { return false }
        return !LinkSettling.cameUp(LinkSettling.key(device), after: lost.at)
    }

    /// `renewing`: ends the Bluetooth connection first and opens a new one (see `needsNewConnection`).
    func connect(to device: IOBluetoothDevice, renewing: Bool = false) {
        close()
        let owner = beginSession()
        self.device = device
        let attempt = RFCOMMAttempt(link: self, session: owner)
        self.attempt = attempt

        guard device.isConnected() else {
            page(device, session: owner)
            return
        }
        guard renewing else {
            startSession(after: LinkSettling.remaining(LinkSettling.key(device)))
            return
        }
        isPaging = true
        isEndingOldConnection = true
        disconnectNotification = device.register(forDisconnectNotification: attempt,
            selector: #selector(RFCOMMAttempt.deviceLost(_:device:)))
        endOldConnection(session: owner, tries: Self.disconnectTries)
    }

    /// Asking for the control channel or paging before the headphones are really gone uses the old
    /// connection again, and macOS goes on refusing.
    private func endOldConnection(session owner: Int, tries: Int) {
        guard owner == session, isEndingOldConnection, let device else { return }
        cancelRenewal = nil
        guard device.isConnected() else {
            oldConnectionEnded()
            return
        }
        guard tries > 0 else {
            fail(L("Kulaklık kontrol kanalı yanıt vermedi."))
            return
        }
        _ = device.closeConnection()
        cancelRenewal = wait(Self.disconnectTime) { [weak self] in
            self?.endOldConnection(session: owner, tries: tries - 1)
        }
    }

    private func oldConnectionEnded() {
        isEndingOldConnection = false
        disconnectNotification?.unregister()
        disconnectNotification = nil
        let owner = session
        cancelRenewal?()
        cancelRenewal = wait(Self.pageGap) { [weak self] in
            guard let self, owner == self.session, let device = self.device else { return }
            self.cancelRenewal = nil
            // Headphones often come back by themselves.
            if device.isConnected() {
                self.pageEnded(session: owner, status: kIOReturnSuccess)
            } else {
                self.page(device, session: owner)
            }
        }
    }

    private func page(_ device: IOBluetoothDevice, session owner: Int) {
        // The synchronous call kept the main thread, and with it the menu, until macOS gave up on
        // headphones that are switched off.
        isPaging = true
        let status = BluetoothPage.start(device) { [weak self] in self?.pageEnded(session: owner, status: $0) }
        if status != kIOReturnSuccess { pageEnded(session: owner, status: status) }
    }

    /// The controller's limit for the page ran out.
    func pageTimedOut() { pageEnded(session: session, status: kIOReturnTimeout) }

    func pageEnded(session owner: Int, status: IOReturn) {
        guard owner == session, isPaging, let device else { return }
        isPaging = false
        // A page can also fail because the headphones connected by themselves meanwhile.
        guard status == kIOReturnSuccess || device.isConnected() else {
            onEvent?(.log(String(format: L("Kulaklığa Bluetooth bağlantısı kurulamadı (%@)."), Self.statusText(status))))
            guard owner == session else { return }
            close()
            onEvent?(.unreachable)
            return
        }
        onEvent?(.linkUp)
        guard owner == session else { return }
        startSession(after: LinkSettling.time)
    }

    private func startSession(after delay: TimeInterval) {
        guard let device, let attempt else { return }
        disconnectNotification = device.register(forDisconnectNotification: attempt,
            selector: #selector(RFCOMMAttempt.deviceLost(_:device:)))
        guard delay > 0 else {
            discoverControlService(allowQuery: true)
            return
        }
        let owner = session
        cancelSettling = wait(delay) { [weak self] in self?.settled(session: owner) }
    }

    private func wait(_ delay: TimeInterval, _ body: @escaping () -> Void) -> () -> Void {
        MainActor.assumeIsolated { startTimer(delay) { body() } }
    }

    private func settled(session owner: Int) {
        guard owner == session, isSettling else { return }
        cancelSettling = nil
        onEvent?(.linkUp)
        guard owner == session else { return }
        discoverControlService(allowQuery: true)
    }

    func close() {
        if awaitingChannel, let device, device.isConnected() { lostRequest = (LinkSettling.key(device), Date()) }
        awaitingChannel = false
        session &+= 1
        opened = false
        isPaging = false
        isEndingOldConnection = false
        cancelRenewal?()
        cancelRenewal = nil
        cancelSettling?()
        cancelSettling = nil
        waitingForSDP = false
        disconnectNotification?.unregister()
        disconnectNotification = nil
        let old = channel
        channel = nil
        device = nil
        attempt = nil
        old?.setDelegate(nil)
        old?.close()
    }

    @discardableResult
    func beginSession() -> Int {
        session &+= 1
        return session
    }

    @discardableResult
    func write(_ bytes: [UInt8]) -> Bool {
        DiagnosticsLog.shared.sent(bytes, kind: protocolKind)
        if let writeOverride { return writeOverride(bytes) }
        guard let channel, channel.isOpen(), let count = UInt16(exactly: bytes.count) else { return false }
        var buffer = bytes
        let status = buffer.withUnsafeMutableBytes { channel.writeSync($0.baseAddress, length: count) }
        if status != kIOReturnSuccess {
            let line = String(format: L("Yazma hatası %@"), Self.statusText(status))
            DiagnosticsLog.shared.error(protocolKind, code: "WRITE", detail: line)
            onEvent?(.log(line))
        }
        return status == kIOReturnSuccess
    }

    private func discoverControlService(allowQuery: Bool) {
        guard let device, let attempt else { return }
        for record in recordNames.isEmpty ? services.lazy.compactMap({ device.getServiceRecord(for: $0) }) : namedRecords(device).lazy.compactMap({ $0 }) {
            var id: BluetoothRFCOMMChannelID = 0
            guard record.getRFCOMMChannelID(&id) == kIOReturnSuccess else { continue }
            onEvent?(.log(String(format: L("%@ kontrol servisi bulundu, RFCOMM kanal %@"), label, "\(id)")))
            openAttempts += 1
            var pending: IOBluetoothRFCOMMChannel?
            awaitingChannel = true
            let status = device.openRFCOMMChannelAsync(&pending, withChannelID: id, delegate: attempt)
            guard session == attempt.session else { return }
            if status != kIOReturnSuccess {
                awaitingChannel = false
                fail(String(format: L("Kontrol kanalı açılamadı (%@)."), Self.statusText(status)))
            } else if !opened {
                channel = pending
            }
            return
        }
        guard allowQuery else {
            fail(L("Bu kulaklık desteklenen kontrol servisini sunmuyor."))
            return
        }
        waitingForSDP = true
        if device.performSDPQuery(attempt) != kIOReturnSuccess, session == attempt.session {
            fail(L("Kulaklığın servis listesi okunamadı."))
        }
    }

    private func namedRecords(_ device: IOBluetoothDevice) -> [IOBluetoothSDPServiceRecord] {
        let records = (device.services as? [IOBluetoothSDPServiceRecord] ?? []).filter {
            var id: BluetoothRFCOMMChannelID = 0
            return $0.getRFCOMMChannelID(&id) == kIOReturnSuccess
        }
        return Self.recordOrder(records.map { $0.getServiceName() }, preferred: recordNames).map { records[$0] }
    }

    /// Indices of the records to try, in order of preference. An empty name counts as no name.
    static func recordOrder(_ names: [String?], preferred: [String?]) -> [Int] {
        let names = names.map { $0?.isEmpty == true ? nil : $0 }
        return preferred.flatMap { wanted in names.indices.filter { names[$0] == wanted } }
    }

    func sdpCompleted(session owner: Int?) {
        guard owner == session, waitingForSDP else { return }
        waitingForSDP = false
        discoverControlService(allowQuery: false)
    }

    func channelOpened(session owner: Int?, success: Bool, status: IOReturn = kIOReturnSuccess,
                       channel incoming: IOBluetoothRFCOMMChannel? = nil) {
        guard owner == session, !opened else {
            if let incoming, incoming !== channel {
                incoming.setDelegate(nil)
                incoming.close()
            }
            return
        }
        awaitingChannel = false
        guard success else {
            fail(String(format: L("Kanal açılamadı (%@). Telefondaki kulaklık uygulaması açıksa kapatıp tekrar deneyin."),
                        Self.statusText(status)))
            return
        }
        if let incoming { channel = incoming }
        opened = true
        onEvent?(.opened)
    }

    func channelData(session owner: Int?, _ bytes: [UInt8], channel incoming: IOBluetoothRFCOMMChannel? = nil) {
        guard owner == session, opened, incoming == nil || incoming === channel else { return }
        onEvent?(.data(bytes))
    }

    func channelClosed(session owner: Int?, isCurrentChannel: Bool = true) {
        guard owner == session, isCurrentChannel else { return }
        fail(nil)
    }

    fileprivate func channelEnded(session owner: Int, channel incoming: IOBluetoothRFCOMMChannel?) {
        channelClosed(session: owner, isCurrentChannel: incoming == nil || channel == nil || incoming === channel)
    }

    fileprivate func deviceEnded(session owner: Int) {
        guard owner == session else { return }
        guard !isEndingOldConnection else {
            oldConnectionEnded()
            return
        }
        // Reported late: the pause before the new connection is already running.
        guard cancelRenewal == nil else { return }
        fail(L("Kulaklık bağlantısı kesildi."))
    }

    private func fail(_ reason: String?) {
        close()
        onEvent?(.closed(reason))
    }

    private static func statusText(_ code: IOReturn) -> String {
        String(format: "0x%08x", code)
    }
}

/// IOBluetooth gives the SDP callback only a device, so even two queries for the same device
/// must have separate targets. All callbacks keep the ID assigned when the operation started.
private final class RFCOMMAttempt: NSObject, IOBluetoothRFCOMMChannelDelegate {
    private weak var link: RFCOMMLink?
    let session: Int

    init(link: RFCOMMLink, session: Int) {
        self.link = link
        self.session = session
    }

    @objc func sdpQueryComplete(_ device: IOBluetoothDevice!, status: IOReturn) {
        deliver { $0.sdpCompleted(session: self.session) }
    }

    @objc func deviceLost(_ note: IOBluetoothUserNotification, device: IOBluetoothDevice) {
        deliver { $0.deviceEnded(session: self.session) }
    }

    func rfcommChannelOpenComplete(_ channel: IOBluetoothRFCOMMChannel!, status: IOReturn) {
        deliver { $0.channelOpened(session: self.session, success: status == kIOReturnSuccess, status: status, channel: channel) }
    }

    func rfcommChannelData(_ channel: IOBluetoothRFCOMMChannel!, data pointer: UnsafeMutableRawPointer!, length: Int) {
        guard let pointer, length > 0 else { return }
        let bytes = Array(UnsafeBufferPointer(start: pointer.assumingMemoryBound(to: UInt8.self), count: length))
        deliver { $0.channelData(session: self.session, bytes, channel: channel) }
    }

    func rfcommChannelClosed(_ channel: IOBluetoothRFCOMMChannel!) {
        deliver { $0.channelEnded(session: self.session, channel: channel) }
    }

    private func deliver(_ callback: @escaping (RFCOMMLink) -> Void) {
        DispatchQueue.main.async { [weak link] in
            guard let link else { return }
            callback(link)
        }
    }
}
