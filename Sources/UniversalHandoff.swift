import Foundation
import IOBluetooth
import SwiftUI

/// "Play on Mac / leave to iPhone" and automatic switching for every Bluetooth headphone.
/// Needs no brand adapter: macOS opens the connection (IOBluetooth `openConnection`) and CoreAudio
/// routes the output. Sony headphones additionally switch their multipoint source when the control
/// channel is up.
@MainActor
extension HeadphoneController {
    /// A headphone is known (selected or paired) that the Mac can bring audio to or hand back.
    var canHandOffAudio: Bool {
        guard !isDemo else { return true }
        return genericAdapter != nil || selectedSony != nil || !sonyDevices.isEmpty
    }

    /// Automatic switching can run for the selected headphone while it is not connected to this Mac.
    var canAutoSwitchToMac: Bool {
        guard !isDemo, state != .connected, state != .connecting else { return false }
        return genericAdapter != nil || selectedSony != nil || !sonyDevices.isEmpty
    }

    /// Drops this Mac's connection so the headphones go back to the phone (or another source).
    /// Sony headphones with another connected source switch playback there instead.
    func releaseToPhone() {
        if isDemo {
            if let g = genericAdapter {             // a brand demo: the real adapter with demo headphones
                g.disconnect()
                demoNote = nil
                state = .disconnected(L("Kulaklık telefona bırakıldı."))
                log(L("Kulaklık telefona bırakıldı."))
                return
            }
            let mac = thisMacInDeviceList?.mac
            if let other = pairedDevices.first(where: { $0.connected && $0.mac != mac }) { switchPlayback(to: other) }
            return
        }
        UniversalHandoffClock.shared.releasedAt = Date()
        UniversalHandoffClock.shared.releasedToPhone = true
        cancelPlaybackPull()                                    // a "Play on Mac" still under way must not win
        UniversalHandoffClock.shared.routeGeneration += 1
        if let g = genericAdapter {
            userDisconnected = true
            connectJobs.cancelAll()
            g.disconnect()
            state = .disconnected(L("Kulaklık telefona bırakıldı."))
            log(L("Kulaklık telefona bırakıldı."))
            return
        }
        if canSendSony, let other = pairedDevices.first(where: { $0.connected && $0.mac != hostAddress }) {
            log(String(format: L("Ses %@ cihazına bırakılıyor"), other.name))
            switchPlayback(to: other)
            return
        }
        let device = selectedSony
        disconnectSony()
        if let device, device.isConnected() { device.closeConnection() }
        state = .disconnected(L("Kulaklık telefona bırakıldı."))
        log(L("Kulaklık telefona bırakıldı."))
    }

    /// "Disconnect" means stay away. "Leave to iPhone" only gives them away now: headphones that come back
    /// to this Mac later are used again.
    var staysDisconnected: Bool {
        let clock = UniversalHandoffClock.shared
        return userDisconnected
            && !(clock.releasedToPhone && Date().timeIntervalSince(clock.releasedAt) > UniversalHandoffClock.releaseGrace)
    }

    /// Audio started on the Mac while the headphones are elsewhere (automatic switching).
    /// `started` runs only when a switch really begins.
    func macPlaybackStarted(started: () -> Void = {}) {
        guard !isDemo, Date().timeIntervalSince(UniversalHandoffClock.shared.releasedAt) > UniversalHandoffClock.releaseGrace
        else { return }
        let clock = UniversalHandoffClock.shared
        // "Disconnect" means stay away; "leave to iPhone" lets automatic switching bring it back.
        guard !userDisconnected || clock.releasedToPhone else { return }
        if let g = genericAdapter { g.playbackStartedOnMac(started: started); return }
        guard Date().timeIntervalSince(clock.lastSonyPull) > UniversalHandoffClock.cooldown,
              selectedSony != nil || !sonyDevices.isEmpty else { return }
        clock.lastSonyPull = Date()
        started()
        log(L("Mac'te ses başladı → ses Mac'e alınıyor"))
        playOnMac()
    }

    /// After a Sony pull, makes the headphones the Mac's output as soon as CoreAudio lists them.
    func routeSonyOutputWhenReady(routing: AudioRouting = CoreAudioRouting(), polls: Int = 60) {
        guard let device = selectedSony ?? sonyDevices.first else { return }
        let clock = UniversalHandoffClock.shared
        clock.routeGeneration += 1
        let generation = clock.routeGeneration
        let name = device.displayName, address = device.addressString ?? ""
        func poll(_ remaining: Int) {
            guard clock.routeGeneration == generation, remaining > 0 else { return }
            if let out = routing.outputDevice(name: name, address: address) {
                if routing.defaultOutput() != out { routing.setDefaultOutput(out) }
                return
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { MainActor.assumeIsolated { poll(remaining - 1) } }
        }
        poll(polls)
    }
}

/// Timestamps shared by the universal handoff paths.
@MainActor
final class UniversalHandoffClock {
    static let shared = UniversalHandoffClock()
    /// Same pause as the generic adapter between two automatic pulls.
    static let cooldown: TimeInterval = 15
    /// After "leave to iPhone", Mac audio that is still playing does not pull the headphones straight back.
    static let releaseGrace: TimeInterval = 10
    var lastSonyPull = Date.distantPast
    var releasedAt = Date.distantPast
    var releasedToPhone = false
    var routeGeneration = 0
}

/// Shown for every headphone, whatever its brand adapter: the sound handoff and automatic switching.
struct UniversalHandoffSection: View {
    @EnvironmentObject var hp: HeadphoneController

    var body: some View {
        Section {
            HStack {
                Button(L("Sesi Mac'e al")) { hp.playOnMac() }
                Button(L("iPhone'a bırak")) { hp.releaseToPhone() }
                    .disabled(hp.state != .connected)
            }
            .disabled(!hp.canHandOffAudio)
            Toggle(L("Mac'te ses başlayınca kulaklığa geç"), isOn: hp.autoPullBinding)
            if let level = hp.battery {
                LabeledContent(L("Pil"), value: percentText(level))
            }
        } header: {
            Text(L("Ses geçişi"))
        } footer: {
            Text(L("Marka adaptörü gerekmez: macOS bağlantıyı açar ve ses çıkışını kulaklığa yönlendirir. Pil, kulaklık bildiriyorsa gösterilir."))
        }
    }
}

/// Menu bar: hand the sound to the Mac or back to the phone, for every connected headphone.
struct MenuHandoffButtons: View {
    @EnvironmentObject var hp: HeadphoneController

    var body: some View {
        // Side by side when both texts fit in full, else one below the other.
        ViewThatFits(in: .horizontal) {
            HStack { buttons }
            VStack(spacing: 8) { buttons }
        }
        .controlSize(.large)
    }

    @ViewBuilder private var buttons: some View {
        Button { hp.playOnMac() } label: {
            Label("Sesi Mac'e al", systemImage: "laptopcomputer").fixedSize().frame(maxWidth: .infinity)
        }
        Button { hp.releaseToPhone() } label: {
            Label("iPhone'a bırak", systemImage: "iphone").fixedSize().frame(maxWidth: .infinity)
        }
    }
}
