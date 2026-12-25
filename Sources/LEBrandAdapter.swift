// Bluetooth LE control services of experimental brand adapters (JBL LIVE 770NC, QCY MeloBuds Pro):
// the CoreBluetooth transport and the adapter base that opens it after the classic connection.
@preconcurrency import CoreBluetooth
import Foundation

/// Where an adapter's control service is and how its peripheral is found.
struct LEControlProfile {
    var service: CBUUID
    /// Looked up inside `service` only: other services may repeat the same characteristic number.
    var write: CBUUID
    /// The characteristic whose subscription opens the channel; nil: any that notifies.
    var notify: CBUUID? = nil
    /// Read once when the channel opens; the values arrive as `.data`.
    var readOnOpen: [CBUUID] = []
    /// Bluetooth company ID in the advertisement, for devices that do not advertise the service.
    var advertisedCompany: UInt16? = nil
}

/// A byte pipe to the headphones' LE control service (a fake one in tests).
@MainActor
protocol LETransport: AnyObject {
    var onEvent: ((RFCOMMLink.Event) -> Void)? { get set }
    func open(name: String)
    func close()
    func write(_ bytes: [UInt8]) -> Bool
}

/// Base for adapters whose control channel is an LE service instead of an RFCOMM channel.
@MainActor
class LEBrandAdapter: QueuedBrandAdapter {
    class var leProfile: LEControlProfile { fatalError("set by the subclass") }
    override class var openFailureCode: String { "LE_FAIL" }
    static let openTimeout: TimeInterval = 10

    let transport: LETransport
    private var bleRequested = false
    private var attempt = 0

    required convenience init(device: BluetoothDeviceHandle, identity: DeviceIdentity, host: AdapterHost) {
        self.init(device: device, identity: identity, host: host,
                  makeBasic: { GenericBluetoothAdapter(device: device, identity: identity, host: $0, battery: MacBattery(name: identity.name)) },
                  transport: LEControlLink(profile: Self.leProfile), schedule: GenericBluetoothAdapter.mainQueue)
    }

    required init(device: BluetoothDeviceHandle, identity: DeviceIdentity, host: AdapterHost,
                  makeBasic: (AdapterHost) -> GenericBluetoothAdapter, transport: LETransport,
                  schedule: @escaping (TimeInterval, @escaping @MainActor () -> Void) -> Void) {
        self.transport = transport
        // No RFCOMM: the LE service is opened in `adapter(_:didChange:)`.
        super.init(device: device, identity: identity, host: host, makeBasic: makeBasic, openChannel: { _, _ in })
        self.schedule = schedule
        transport.onEvent = { [weak self] event in self?.handleLink(event) }
        link.writeOverride = { [weak self] bytes in
            MainActor.assumeIsolated { self?.transport.write(bytes) ?? false }
        }
    }

    override func adapter(_ adapter: HeadphoneAdapter, didChange state: HeadphoneController.ConnectionState) {
        super.adapter(adapter, didChange: state)
        switch state {
        case .connected: openBLE()
        case .disconnected: closeBLE()
        default: break
        }
    }

    override func disconnect() { closeBLE(); super.disconnect() }
    override func deactivate() { closeBLE(); super.deactivate() }
    override func connectionLost() { closeBLE(); super.connectionLost() }

    override func handleLink(_ event: RFCOMMLink.Event) {
        if case .closed = event {
            // Also covers a session given up after missed replies: the LE connection must not stay open.
            if bleRequested, gaveUp { transport.close() }
            bleRequested = false
            attempt &+= 1
        }
        super.handleLink(event)
    }

    private func openBLE() {
        guard !bleRequested else { return }
        bleRequested = true
        attempt &+= 1
        let mine = attempt
        transport.open(name: identity.name)
        schedule(Self.openTimeout) { [weak self] in
            guard let self, self.attempt == mine, self.bleRequested, !self.channelOpen else { return }
            self.logFailure("LE_TIMEOUT", L("LE kontrol servisi zaman aşımına uğradı; temel kontroller sürüyor"))
            self.closeBLE()
        }
    }

    private func closeBLE() {
        guard bleRequested || channelOpen else { return }
        bleRequested = false
        attempt &+= 1
        transport.close()
        // Closing is our own decision: tell the base layer the vendor session is gone.
        if channelOpen { super.handleLink(.closed(nil)) }
    }
}

/// CoreBluetooth transport: takes the LE peripheral macOS already has connected with the control
/// service and a matching name; if there is none it scans for that service (or for the brand's company
/// ID) and connects to the advertiser with the matching name. It subscribes to the notify / indicate characteristics
/// and counts as open only after a subscription succeeded; writes go only to the documented one. The
/// adapter's open timeout ends a scan that finds nothing.
@MainActor
final class LEControlLink: NSObject, LETransport {
    var onEvent: ((RFCOMMLink.Event) -> Void)?

    private let profile: LEControlProfile

    init(profile: LEControlProfile) {
        self.profile = profile
        super.init()
    }

    private var central: CBCentralManager?
    private var peripheral: CBPeripheral?
    private var writable: CBCharacteristic?
    private var name = ""
    private var opened = false
    private var scanning = false

    func open(name: String) {
        close()
        self.name = name
        guard BLEDeviceInfoReader.mayUseBluetoothLE else {
            onEvent?(.closed(L("Bluetooth LE kullanılamıyor")))
            return
        }
        central = CBCentralManager(delegate: self, queue: .main, options: [CBCentralManagerOptionShowPowerAlertKey: false])
    }

    func close() {
        let p = peripheral
        peripheral = nil
        writable = nil
        opened = false
        if scanning { central?.stopScan(); scanning = false }
        p?.delegate = nil
        if let p { central?.cancelPeripheralConnection(p) }
        central?.delegate = nil
        central = nil
    }

    func write(_ bytes: [UInt8]) -> Bool {
        guard opened, let p = peripheral, let c = writable else { return false }
        let type: CBCharacteristicWriteType = c.properties.contains(.write) ? .withResponse : .withoutResponse
        p.writeValue(Data(bytes), for: c, type: type)
        return true
    }

    private func fail(_ reason: String?) {
        close()
        onEvent?(.closed(reason))
    }

    private func start(_ central: CBCentralManager) {
        let known = central.retrieveConnectedPeripherals(withServices: [profile.service]).filter { Self.sameName($0.name, name) }
        if known.count == 1 {
            connect(known[0], central)
            return
        }
        // Not connected over LE yet: look for the advertiser of the control service.
        scanning = true
        central.scanForPeripherals(withServices: profile.advertisedCompany == nil ? [profile.service] : nil)
    }

    private func connect(_ p: CBPeripheral, _ central: CBCentralManager) {
        peripheral = p
        p.delegate = self
        central.connect(p)
    }

    // Pure decisions, kept apart from CoreBluetooth so tests can check them.

    /// A scan result is taken when its peripheral name or advertised local name is the device's.
    static func discoveryMatches(peripheralName: String?, advertisedName: String?, deviceName: String) -> Bool {
        [peripheralName, advertisedName].contains { sameName($0, deviceName) }
    }

    /// Like `BLEDeviceInfo.sameDevice`, but "LIVE770NC" and "Live 770NC" are the same name.
    static func sameName(_ peripheralName: String?, _ deviceName: String) -> Bool {
        // "Pro+" is another model than "Pro"; the shared rule below drops the sign.
        guard let peripheralName, peripheralName.contains("+") == deviceName.contains("+") else { return false }
        if BLEDeviceInfo.sameDevice(peripheralName: peripheralName, deviceName: deviceName) { return true }
        let a = DeviceIdentity.squash(peripheralName), b = DeviceIdentity.squash(deviceName)
        return !a.isEmpty && a == b
    }

    /// Manufacturer data starts with the company ID, little-endian.
    static func companyMatches(_ data: Data?, _ company: UInt16?) -> Bool {
        guard let company else { return true }
        guard let data, data.count >= 2 else { return false }
        return Array(data.prefix(2)) == [UInt8(company & 0xFF), UInt8(company >> 8)]
    }

    /// Whether a confirmed subscription to `characteristic` opens the channel.
    static func opens(_ characteristic: CBUUID, required: CBUUID?) -> Bool { required == nil || required == characteristic }

    /// Indices of the characteristics to subscribe to (notify or indicate).
    static func subscriptionTargets(_ properties: [CBCharacteristicProperties]) -> [Int] {
        properties.indices.filter { properties[$0].contains(.notify) || properties[$0].contains(.indicate) }
    }

    /// The channel opens only when a subscription succeeded.
    static func subscriptionOpens(error: Error?, isNotifying: Bool) -> Bool { error == nil && isNotifying }
}

extension LEControlLink: CBCentralManagerDelegate, CBPeripheralDelegate {
    nonisolated func centralManagerDidUpdateState(_ central: CBCentralManager) {
        MainActor.assumeIsolated {
            guard central === self.central else { return }
            switch central.state {
            case .poweredOn: if peripheral == nil { start(central) }
            case .unknown, .resetting: break
            default: fail(L("Bluetooth LE kapalı"))
            }
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                                    advertisementData: [String: Any], rssi RSSI: NSNumber) {
        MainActor.assumeIsolated {
            guard central === self.central, scanning, self.peripheral == nil,
                  Self.companyMatches(advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data, profile.advertisedCompany),
                  Self.discoveryMatches(peripheralName: peripheral.name,
                                        advertisedName: advertisementData[CBAdvertisementDataLocalNameKey] as? String,
                                        deviceName: name) else { return }
            central.stopScan()
            scanning = false
            connect(peripheral, central)
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        MainActor.assumeIsolated {
            guard central === self.central, peripheral === self.peripheral else { return }
            peripheral.discoverServices([profile.service])
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        MainActor.assumeIsolated {
            guard central === self.central, peripheral === self.peripheral else { return }
            fail(error?.localizedDescription)
        }
    }

    nonisolated func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        MainActor.assumeIsolated {
            guard central === self.central, peripheral === self.peripheral else { return }
            fail(error?.localizedDescription)
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        MainActor.assumeIsolated {
            guard peripheral === self.peripheral else { return }
            guard error == nil, let s = peripheral.services?.first(where: { $0.uuid == profile.service }) else {
                fail(L("LE kontrol servisi bulunamadı"))
                return
            }
            peripheral.discoverCharacteristics(nil, for: s)
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        MainActor.assumeIsolated {
            guard peripheral === self.peripheral, !opened else { return }
            let chars = error == nil ? service.characteristics ?? [] : []
            let targets = Self.subscriptionTargets(chars.map(\.properties))
            guard !targets.isEmpty else {
                fail(L("LE kontrol servisinde bildirim özelliği yok"))
                return
            }
            writable = chars.first { $0.uuid == profile.write }
            for i in targets { peripheral.setNotifyValue(true, for: chars[i]) }
            // Opens in didUpdateNotificationStateFor, once a subscription is confirmed.
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        MainActor.assumeIsolated {
            guard peripheral === self.peripheral, !opened,
                  Self.opens(characteristic.uuid, required: profile.notify) else { return }
            if let error {
                fail(String(format: L("LE bildirim aboneliği başarısız: %@"), error.localizedDescription))
                return
            }
            guard Self.subscriptionOpens(error: error, isNotifying: characteristic.isNotifying) else { return }
            opened = true
            onEvent?(.opened)
            for c in characteristic.service?.characteristics ?? [] where profile.readOnOpen.contains(c.uuid) {
                peripheral.readValue(for: c)
            }
        }
    }

    nonisolated func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        MainActor.assumeIsolated {
            guard peripheral === self.peripheral, opened, error == nil, let v = characteristic.value, !v.isEmpty else { return }
            onEvent?(.data([UInt8](v)))
        }
    }
}
