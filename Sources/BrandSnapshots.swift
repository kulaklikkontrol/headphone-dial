#if DEBUG
// Screenshots of the brand screens with demo headphones, drawn off screen (works with the display
// asleep): HeadphoneControl -snapshotBrands /path/to/dir. Debug builds only.
import AppKit
import SwiftUI

@MainActor
enum BrandSnapshots {
    struct Shot {
        var file: String
        var brand: String?
        var model: String?
        var tab: MainTab = .device
        var dark = false
        var kind: Kind = .main
        enum Kind { case main, welcome, menuBar, brandsSettings, disconnected }
    }

    static func runIfAsked(_ hp: HeadphoneController) {
        guard let dir = UserDefaults.standard.string(forKey: "snapshotBrands") else { return }
        let url = URL(fileURLWithPath: dir, isDirectory: true)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        Task { @MainActor in
            for shot in shots() {
                await render(shot, hp: hp, to: url.appendingPathComponent(shot.file))
            }
            hp.stopDemo()
            NSApp.terminate(nil)
        }
    }

    /// One "Headphones" tab per brand (a model with noise control when it has one), plus the other screens.
    static func shots() -> [Shot] {
        var list: [Shot] = []
        for b in BrandCatalog.brands {
            let m = b.models.first { $0.hasNoiseControl && $0.isTrueWireless } ?? b.models.first { $0.hasNoiseControl } ?? b.models.first
            list.append(Shot(file: "\(b.id)-device.png", brand: b.id, model: m?.id))
        }
        list += [
            Shot(file: "sony-wh1000xm5-sound.png", brand: nil, model: nil, tab: .sound),
            Shot(file: "sony-wh1000xm5-settings.png", brand: nil, model: nil, tab: .settings),
            Shot(file: "jbl-tour-pro-3-sound.png", brand: "jbl", model: "jbl-tour-pro-3", tab: .sound),
            Shot(file: "bose-qc-ultra-sound-dark.png", brand: "bose", model: "bose-qc-ultra-headphones-2nd-gen", tab: .sound, dark: true),
            Shot(file: "apple-airpods-pro-3-sound.png", brand: "apple", model: "apple-airpods-pro-3", tab: .sound),
            Shot(file: "sennheiser-momentum-4-device-dark.png", brand: "sennheiser", model: "sennheiser-momentum-4-wireless", dark: true),
            Shot(file: "samsung-welcome.png", brand: "samsung", model: "samsung-galaxy-buds3-pro", kind: .welcome),
            Shot(file: "beats-welcome-dark.png", brand: "beats", model: "beats-studio-pro", dark: true, kind: .welcome),
            Shot(file: "nothing-menubar.png", brand: "nothing", model: "nothing-ear-3", kind: .menuBar),
            Shot(file: "settings-brands.png", kind: .brandsSettings),
            Shot(file: "disconnected.png", kind: .disconnected),
        ]
        return list
    }

    private static func render(_ shot: Shot, hp: HeadphoneController, to file: URL) async {
        if shot.kind == .disconnected || shot.kind == .brandsSettings {
            if hp.isDemo { hp.stopDemo() }
        } else if let brand = shot.brand {
            hp.startDemo(brandID: brand, modelID: shot.model)
        } else {
            hp.startDemo()
        }
        UserDefaults.standard.set(shot.tab.rawValue, forKey: "selectedTab")
        try? await Task.sleep(for: .milliseconds(400))

        let store = ProfileStore.shared
        let content: AnyView
        var size = NSSize(width: 560, height: 820)
        switch shot.kind {
        case .main, .disconnected:
            content = AnyView(MainView().environmentObject(hp).environmentObject(store))
        case .welcome:
            guard let match = hp.brandMatch else { return }
            content = AnyView(BrandWelcomeView(match: match).environmentObject(hp).background(.background))
            size = NSSize(width: 460, height: 560)
        case .menuBar:
            content = AnyView(MenuBarView().environmentObject(hp).environmentObject(store)
                .brandTint(hp.brandMatch).frame(width: 340).background(.background))
            size = NSSize(width: 340, height: 420)
        case .brandsSettings:
            content = AnyView(Form { BrandsSettingsSection() }.formStyle(.grouped)
                .environmentObject(hp).environmentObject(store))
            size = NSSize(width: 560, height: 820)
        }

        let window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.borderless],
                              backing: .buffered, defer: false)
        window.appearance = NSAppearance(named: shot.dark ? .darkAqua : .aqua)
        let host = NSHostingView(rootView: content)
        host.frame = NSRect(origin: .zero, size: size)
        window.contentView = host
        if shot.kind == .welcome || shot.kind == .menuBar {
            let fit = host.fittingSize
            if fit.height > 50 { size.height = fit.height; window.setContentSize(size); host.frame.size = size }
        }
        window.setFrameOrigin(NSPoint(x: -10000, y: -10000))
        window.orderFrontRegardless()
        try? await Task.sleep(for: .milliseconds(900))
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
        host.cacheDisplay(in: host.bounds, to: rep)
        if let png = rep.representation(using: .png, properties: [:]) { try? png.write(to: file) }
        window.orderOut(nil)
    }
}
#endif
