import AppKit
import Foundation

/// Scripted walk through the demo for recording the App Store preview: launch with
/// `-demoTour YES`. It drives the real window with the demo's sample data (nothing is sent to any
/// headphones) and plays one automatic switch: audio starts on the Mac while the iPhone is
/// playing, and the app moves the headphones' audio to the Mac.
@MainActor
enum DemoTour {
    static let launchKey = "demoTour"
    static var isRequested: Bool { UserDefaults.standard.bool(forKey: launchKey) }

    /// Seconds from the start and the step to run then; about 26 s in total.
    static func steps(_ hp: HeadphoneController) -> [(TimeInterval, () -> Void)] {
        [
            (0, {
                hp.startDemo()
                play(hp, on: "iPhone")
                show(.devices)
            }),
            (4, {
                hp.demoNote = L("Mac'te ses başladı → ses Mac'e alınıyor")
            }),
            (5.5, { play(hp, on: "MacBook") }),
            (9, {
                hp.demoNote = nil
                show(.sound)
            }),
            (11, { hp.setNoiseMode(.ambient) }),
            (14, {
                hp.setEqPreset(EqualizerPreset(number: 0x16))
                hp.eqBands = [3, 2, 0, -1, -1]
            }),
            (17, { hp.setNoiseMode(.noiseCancelling) }),
            (19.5, { show(.devices) }),
            (21.5, { play(hp, on: "iPhone") }),
            (24, {
                hp.demoNote = L("Mac'te ses başladı → ses Mac'e alınıyor")
            }),
            (25.5, { play(hp, on: "MacBook") }),
        ]
    }

    static func run(_ hp: HeadphoneController) {
        placeWindow()
        for (at, step) in steps(hp) {
            DispatchQueue.main.asyncAfter(deadline: .now() + at) { step() }
        }
    }

    private static func play(_ hp: HeadphoneController, on name: String) {
        if let device = hp.pairedDevices.first(where: { $0.name == name }) { hp.switchPlayback(to: device) }
    }

    private static func show(_ tab: MainTab) {
        UserDefaults.standard.set(tab.rawValue, forKey: "selectedTab")
    }

    /// Same place and size on every run so the recording region stays fixed.
    private static func placeWindow() {
        guard let window = NSApp.windows.first(where: { $0.identifier?.rawValue.hasPrefix("main") == true })
                ?? NSApp.windows.first(where: { $0.isVisible && $0.canBecomeMain }),
              let screen = window.screen ?? NSScreen.main else { return }
        let size = NSSize(width: 560, height: 820)
        let frame = screen.visibleFrame
        window.setFrame(NSRect(x: frame.midX - size.width / 2, y: frame.midY - size.height / 2,
                               width: size.width, height: size.height), display: true)
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }
}
