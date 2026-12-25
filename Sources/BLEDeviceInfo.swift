// Standard Bluetooth LE services some headphones also offer next to the audio link: Battery Service
// (0x180F) and Device Information (0x180A). Both are public Bluetooth SIG specifications:
// no vendor protocol. Read only, and only from a peripheral macOS already has connected.
@preconcurrency import CoreBluetooth
import Foundation

struct BLEDeviceInfo: Equatable {
    var battery: Int?
    var manufacturer: String?
    var model: String?
    var firmware: String?

    var isEmpty: Bool { battery == nil && manufacturer == nil && model == nil && firmware == nil }

    static let batteryService = CBUUID(string: "180F")
    static let deviceInfoService = CBUUID(string: "180A")
    static let batteryLevel = CBUUID(string: "2A19")
    static let manufacturerName = CBUUID(string: "2A29")
    static let modelNumber = CBUUID(string: "2A24")
    static let firmwareRevision = CBUUID(string: "2A26")
    static let systemID = CBUUID(string: "2A23")

    /// Compare the DIS System ID only when it encodes the classic address as an EUI-64.
    /// The GATT value is least-significant octet first (SIG GATT Specification Supplement).
    static func verifiesAddress(_ address: String, systemID: Data?) -> Bool {
        let parts = DeviceIdentity.normalizedAddress(address).split(separator: ":", omittingEmptySubsequences: false)
        let bytes = parts.compactMap { $0.count == 2 ? UInt8($0, radix: 16) : nil }
        guard parts.count == 6, bytes.count == 6, bytes.contains(where: { $0 != 0 }), let systemID else { return false }
        let eui64 = Array(bytes.prefix(3)) + [0xFF, 0xFE] + Array(bytes.suffix(3))
        return systemID.elementsEqual(eui64.reversed())
    }

    /// Battery Level is one byte, 0–100 %.
    static func parseBattery(_ data: Data?) -> Int? {
        guard let b = data?.first, b <= 100 else { return nil }
        return Int(b)
    }

    /// UTF-8 strings, sometimes padded with NULs or spaces.
    static func parseString(_ data: Data?) -> String? {
        guard let data, let s = String(data: data, encoding: .utf8) else { return nil }
        let t = s.trimmingCharacters(in: CharacterSet(charactersIn: "\0").union(.whitespacesAndNewlines))
        return t.isEmpty ? nil : t
    }

    /// A candidate name, ignoring case, punctuation and the LE marker some dual-mode headphones add.
    static func sameDevice(peripheralName: String?, deviceName: String) -> Bool {
        guard let p = peripheralName else { return false }
        func clean(_ s: String) -> String {
            var n = BrandCatalog.normalize(s)
            if n.hasPrefix("le ") { n.removeFirst(3) }
            if n.hasSuffix(" le") { n.removeLast(3) }
            return n
        }
        let a = clean(p), b = clean(deviceName)
        return !a.isEmpty && a == b
    }
}

extension BLEDeviceInfo {
    /// A name can nominate a candidate. The System ID still has to verify its physical identity.
    static func uniqueMatch<P>(_ candidates: [P], name: (P) -> String?, deviceName: String) -> P? {
        let same = candidates.filter { sameDevice(peripheralName: name($0), deviceName: deviceName) }
        return same.count == 1 ? same[0] : nil
    }
}

/// Waits for the terminal callback before the same peer can start another request. CoreBluetooth
/// delivers no more peripheral-delegate callbacks after its disconnect callback.
struct BLETransportSession<Peer: Equatable> {
    enum State: Equatable {
        case idle, reading(Int, Peer), disconnecting(Peer)
    }

    private(set) var state: State = .idle

    var peer: Peer? {
        switch state {
        case .idle: return nil
        case .reading(_, let peer), .disconnecting(let peer): return peer
        }
    }

    mutating func start(_ requestID: Int, peer: Peer) { state = .reading(requestID, peer) }

    func request(for peer: Peer) -> Int? {
        guard case .reading(let id, let current) = state, peer == current else { return nil }
        return id
    }

    mutating func cancel(_ requestID: Int) -> Peer? {
        guard case .reading(let id, let peer) = state, id == requestID else { return nil }
        state = .disconnecting(peer)
        return peer
    }

    mutating func terminated(_ peer: Peer) -> Int? {
        if state == .disconnecting(peer) { state = .idle; return nil }
        guard let id = request(for: peer) else { return nil }
        state = .idle
        return id
    }
}

/// The request lifecycle of `BLEDeviceInfoReader`, without CoreBluetooth: reads run one at a time in
/// order, each request has its own id and completes exactly once — with a result, nil, or at the
/// latest when its time is up (also when Bluetooth never becomes ready).
@MainActor
final class BLEReadQueue {
    struct Request: Equatable {
        let id: Int
        let name: String
        let address: String
    }
    typealias Completion = @MainActor (BLEDeviceInfo?) -> Void

    /// For the active read; a waiting request gets twice this before it gives up.
    let timeout: TimeInterval
    /// A read can start now (Bluetooth powered on).
    var isReady: @MainActor () -> Bool = { true }
    /// Starts reading the active request; the owner calls `finish(id:with:)` when it is done.
    var begin: @MainActor (Request) -> Void = { _ in }
    /// The active read ended (finished, timed out or failed).
    var end: @MainActor (Request) -> Void = { _ in }
    /// What the active read has so far, when its time is up.
    var partial: @MainActor () -> BLEDeviceInfo? = { nil }

    private(set) var active: Request?
    private var waiting: [Request] = []
    private var completions: [Int: Completion] = [:]
    private var lastID = 0

    init(timeout: TimeInterval) { self.timeout = timeout }

    var pendingCount: Int { completions.count }

    @discardableResult
    func enqueue(name: String, address: String, completion: @escaping Completion) -> Int {
        lastID += 1
        let r = Request(id: lastID, name: name, address: address)
        completions[r.id] = completion
        waiting.append(r)
        after(timeout * 2) { [weak self] in
            guard let self, self.waiting.contains(r) else { return }
            self.finish(id: r.id, with: nil)
        }
        resume()
        return r.id
    }

    /// Starts the next waiting request when nothing is running and Bluetooth is ready.
    func resume() {
        guard active == nil, !waiting.isEmpty, isReady() else { return }
        let r = waiting.removeFirst()
        active = r
        after(timeout) { [weak self] in
            guard let self, self.active?.id == r.id else { return }
            self.finish(id: r.id, with: self.partial())
        }
        begin(r)
    }

    /// Completes request `id` once; later calls (a late callback, the timer) do nothing.
    func finish(id: Int, with result: BLEDeviceInfo?) {
        guard let completion = completions.removeValue(forKey: id) else { return }
        waiting.removeAll { $0.id == id }
        if let a = active, a.id == id {
            active = nil
            end(a)
        }
        completion(result)
        resume()
    }

    /// Bluetooth turned off or access was refused: nothing waiting can be read.
    func failAll() {
        let queued = waiting.map(\.id)
        waiting.removeAll()
        if let a = active { finish(id: a.id, with: nil) }
        for id in queued { finish(id: id, with: nil) }
    }

    private func after(_ seconds: TimeInterval, _ body: @escaping @MainActor () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { MainActor.assumeIsolated { body() } }
    }
}

/// Reads `BLEDeviceInfo` from a peripheral that macOS has already connected (it never scans).
@MainActor
final class BLEDeviceInfoReader: NSObject {
    static let shared = BLEDeviceInfoReader()

    static let timeout: TimeInterval = 8

    private var central: CBCentralManager?
    private let queue = BLEReadQueue(timeout: BLEDeviceInfoReader.timeout)
    private var transport = BLETransportSession<CBPeripheral>()
    private var info = BLEDeviceInfo()
    private var verified = false
    private var connected = false
    private var discoveredServices = false
    private var batteryService: CBService?
    private var servicesLeft: Set<ObjectIdentifier> = []
    private var valuesLeft: Set<ObjectIdentifier> = []

    /// Verified device information cached by classic Bluetooth address for automatic model matching.
    private var cache: [String: BLEDeviceInfo] = [:]

    func cachedInfo(address: String) -> BLEDeviceInfo? { cache[DeviceIdentity.normalizedAddress(address)] }

    /// macOS ends a process that opens CoreBluetooth without its own usage description: only the app
    /// does (not the test runner).
    static let mayUseBluetoothLE = Bundle.main.bundlePath.hasSuffix(".app")
        && Bundle.main.object(forInfoDictionaryKey: "NSBluetoothAlwaysUsageDescription") != nil

    override init() {
        super.init()
        queue.isReady = { [unowned self] in self.central?.state == .poweredOn && self.transport.state == .idle }
        queue.begin = { [unowned self] in self.begin($0) }
        queue.end = { [unowned self] request in self.endRead(request.id) }
        queue.partial = { [unowned self] in self.result }
    }

    /// Calls back once. A peripheral must already be connected to macOS and must prove its identity
    /// via the DIS System ID before its battery or device information can be used.
    func read(name: String, address: String, completion: @escaping @MainActor (BLEDeviceInfo?) -> Void) {
        guard Self.mayUseBluetoothLE else { completion(nil); return }
        if central == nil {
            // Created on first use: the app already has Bluetooth access (IOBluetooth). The queue
            // starts when it reports its state.
            central = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: false])
        }
        guard let central, central.state == .poweredOn || central.state == .unknown else {
            completion(nil)
            return
        }
        let key = DeviceIdentity.normalizedAddress(address)
        queue.enqueue(name: name, address: key) { [weak self] result in
            if let result, result.model != nil { self?.cache[key] = result }
            completion(result)
        }
    }

    private func begin(_ r: BLEReadQueue.Request) {
        guard let central,
              let p = BLEDeviceInfo.uniqueMatch(
                central.retrieveConnectedPeripherals(withServices: [BLEDeviceInfo.batteryService, BLEDeviceInfo.deviceInfoService]),
                name: { $0.name }, deviceName: r.name) else {
            queue.finish(id: r.id, with: nil)
            return
        }
        transport.start(r.id, peer: p)
        p.delegate = self
        central.connect(p)
    }

    private func endRead(_ id: Int) {
        // Cancelling is asynchronous. Keep the transport reserved until CoreBluetooth confirms it.
        if let peer = transport.cancel(id) {
            peer.delegate = nil
            central?.cancelPeripheralConnection(peer)
        }
        info = BLEDeviceInfo()
        verified = false
        connected = false
        discoveredServices = false
        batteryService = nil
        servicesLeft.removeAll()
        valuesLeft.removeAll()
    }

    private var result: BLEDeviceInfo? { verified && !info.isEmpty ? info : nil }

    private func completeIfDone() {
        guard servicesLeft.isEmpty, valuesLeft.isEmpty, let request = queue.active else { return }
        queue.finish(id: request.id, with: result)
    }

    private func currentRequest(_ peer: CBPeripheral) -> BLEReadQueue.Request? {
        guard transport.peer === peer, let request = queue.active,
              transport.request(for: peer) == request.id else { return nil }
        return request
    }

    private func discover(_ uuids: [CBUUID], in service: CBService, of peer: CBPeripheral) {
        servicesLeft.insert(ObjectIdentifier(service))
        peer.discoverCharacteristics(uuids, for: service)
    }

    private func read(_ characteristic: CBCharacteristic, from peer: CBPeripheral) {
        if valuesLeft.insert(ObjectIdentifier(characteristic)).inserted {
            peer.readValue(for: characteristic)
        }
    }

    private func connectionEnded(_ manager: CBCentralManager, peer: CBPeripheral, result: BLEDeviceInfo?) {
        guard manager === central, transport.peer === peer else { return }
        if let id = transport.terminated(peer) {
            peer.delegate = nil
            queue.finish(id: id, with: result)
        } else {
            queue.resume()
        }
    }
}

extension BLEDeviceInfoReader: CBCentralManagerDelegate, CBPeripheralDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        MainActor.assumeIsolated {
            guard central === self.central else { return }
            switch central.state {
            case .poweredOn: queue.resume()
            case .unknown: break
            default:
                // CoreBluetooth invalidates the transport. A new manager isolates any late events.
                central.delegate = nil
                self.central = nil
                transport.peer?.delegate = nil
                transport = BLETransportSession()
                queue.failAll()
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        MainActor.assumeIsolated {
            guard central === self.central, currentRequest(peripheral) != nil, !connected else { return }
            connected = true
            peripheral.discoverServices([BLEDeviceInfo.deviceInfoService, BLEDeviceInfo.batteryService])
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        MainActor.assumeIsolated { connectionEnded(central, peer: peripheral, result: nil) }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        MainActor.assumeIsolated { connectionEnded(central, peer: peripheral, result: result) }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        MainActor.assumeIsolated {
            guard currentRequest(peripheral) != nil, connected, !discoveredServices else { return }
            discoveredServices = true
            let services = error == nil ? peripheral.services ?? [] : []
            batteryService = services.first { $0.uuid == BLEDeviceInfo.batteryService }
            if let deviceInfo = services.first(where: { $0.uuid == BLEDeviceInfo.deviceInfoService }) {
                discover([BLEDeviceInfo.systemID, BLEDeviceInfo.manufacturerName, BLEDeviceInfo.modelNumber,
                          BLEDeviceInfo.firmwareRevision], in: deviceInfo, of: peripheral)
            }
            completeIfDone()
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        MainActor.assumeIsolated {
            guard currentRequest(peripheral) != nil, servicesLeft.remove(ObjectIdentifier(service)) != nil else { return }
            let uuid = verified ? BLEDeviceInfo.batteryLevel : BLEDeviceInfo.systemID
            if error == nil, let characteristic = service.characteristics?.first(where: { $0.uuid == uuid }) {
                read(characteristic, from: peripheral)
            }
            completeIfDone()
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        MainActor.assumeIsolated {
            guard let request = currentRequest(peripheral), valuesLeft.remove(ObjectIdentifier(characteristic)) != nil else { return }
            if error == nil {
                switch characteristic.uuid {
                case BLEDeviceInfo.systemID:
                    verified = BLEDeviceInfo.verifiesAddress(request.address, systemID: characteristic.value)
                    if verified {
                        let wanted = [BLEDeviceInfo.manufacturerName, BLEDeviceInfo.modelNumber, BLEDeviceInfo.firmwareRevision]
                        for field in characteristic.service?.characteristics ?? [] where wanted.contains(field.uuid) {
                            read(field, from: peripheral)
                        }
                        if let batteryService { discover([BLEDeviceInfo.batteryLevel], in: batteryService, of: peripheral) }
                    }
                case BLEDeviceInfo.batteryLevel: info.battery = BLEDeviceInfo.parseBattery(characteristic.value)
                case BLEDeviceInfo.manufacturerName: info.manufacturer = BLEDeviceInfo.parseString(characteristic.value)
                case BLEDeviceInfo.modelNumber: info.model = BLEDeviceInfo.parseString(characteristic.value)
                case BLEDeviceInfo.firmwareRevision: info.firmware = BLEDeviceInfo.parseString(characteristic.value)
                default: break
                }
            }
            completeIfDone()
        }
    }
}

/// The battery macOS reports, else the headphones' LE Battery Service.
struct MacBattery: BatterySource {
    var system: BatterySource = SystemProfilerBattery()
    /// The Bluetooth name for the LE lookup.
    var name: String

    func read(address: String, completion: @escaping @MainActor (BatteryLevels?) -> Void) {
        system.read(address: address) { levels in
            if let levels { completion(levels); return }
            BLEDeviceInfoReader.shared.read(name: name, address: address) { info in
                completion(info?.battery.map { BatteryLevels(main: $0) })
            }
        }
    }
}

extension BrandCatalog {
    /// A model named in the LE Device Information ("Manufacturer" + "Model Number"). Only a model
    /// match counts: a brand alone is already known from the name or the vendor ID.
    static func match(deviceInfo: BLEDeviceInfo, in brands: [BrandProfile] = brands) -> BrandMatch? {
        guard let model = deviceInfo.model else { return nil }
        let text = [deviceInfo.manufacturer, model].compactMap { $0 }.joined(separator: " ")
        guard var m = match(DeviceIdentity(name: text, address: "", isAudio: true), in: brands), m.model != nil,
              case .modelName(let p) = m.reason else { return nil }
        m.reason = .deviceInfo(p)
        return m
    }
}
