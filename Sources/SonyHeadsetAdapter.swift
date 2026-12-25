import Foundation
@preconcurrency import IOBluetooth

enum SonyControlService {
    static let preference = [
        "956C7B26-D49A-4BA8-B03F-B17D393CB6E2",
        "96CC203E-5068-46AD-B32D-E316F5E069BA"
    ]
    static let identifiers = Set(preference)
    private static let nameFragments = ["WH-1000XM", "WF-1000XM", "LINKBUDS", "WH-CH720", "ULT WEAR", "WH-ULT",
                                         "WH-XB910", "WF-C510", "WF-C700", "WF-C710", "WF-LS9", "WF-L910", "WF-LC900", "SONY"]

    static func match(_ identity: DeviceIdentity) -> Int {
        if !identifiers.isDisjoint(with: identity.serviceUUIDs) { return 100 }
        let name = identity.name.uppercased()
        return nameFragments.contains(where: name.contains) ? 90 : 0
    }
}

@MainActor
final class SonyHeadsetAdapter: HeadphoneAdapter {
    static let kind: AdapterKind = .sony

    static func matchScore(_ identity: DeviceIdentity) -> Int { SonyControlService.match(identity) }

    let identity: DeviceIdentity
    private weak var device: BluetoothDeviceHandle?
    private weak var controller: HeadphoneController?

    init(device: BluetoothDeviceHandle?, identity: DeviceIdentity, controller: HeadphoneController) {
        self.device = device
        self.identity = identity
        self.controller = controller
    }

    var capabilities: HeadphoneCapabilities {
        // Other models start with the macOS layer; each control appears once the headphones answer
        // its read (HeadphoneController.reportSony), so only what the model reports is shown.
        SonyModel.identify(identity.name).verifiedOnHardware ? .full : .basic
    }

    func connect() {
        if let device = device as? IOBluetoothDevice { controller?.connectSony(device) }
    }
    func disconnect() { controller?.disconnectSony() }
    func pullToMac() { controller?.playOnMacSony() }
    func playbackStartedOnMac(started: () -> Void) { started(); pullToMac() }
    func refreshStatus() { controller?.refreshSonyBattery() }
}
