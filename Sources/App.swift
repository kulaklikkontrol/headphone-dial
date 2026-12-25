import AppKit
import SwiftUI

@main
struct HeadphoneControlApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @StateObject private var hp = HeadphoneController.shared
    @StateObject private var store = ProfileStore.shared

    init() {
        // Shortcuts / Siri / widgets run their intents here once the app is up.
        CommandChannel.appHandler = { cmd in try await HeadphoneController.shared.perform(cmd) }
    }

    var body: some Scene {
        Window(Text(verbatim: AppInfo.displayName), id: "main") {
            MainView()
                .environmentObject(hp)
                .environmentObject(store)
                .task {
                    hp.start()
                    if DemoTour.isRequested { DemoTour.run(hp) }
                }
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentMinSize)
        .defaultSize(width: 560, height: 820)

        MenuBarExtra {
            MenuBarView().environmentObject(hp).environmentObject(store).brandTint(hp.brandMatch)
        } label: {
            MenuBarLabel(hp: hp)
        }
        .menuBarExtraStyle(.window)
    }
}

/// The menu bar item. Icon only when the user turned the percentage off: a narrower item is less
/// likely to be the one macOS drops next to the notch.
private struct MenuBarLabel: View {
    @ObservedObject var hp: HeadphoneController
    @AppStorage(AppPresence.menuBarBatteryKey) private var showsBattery = true
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: hp.menuBarSymbol)
                .accessibilityLabel(Text(verbatim: AppPresence.menuBarDescription(connected: hp.state == .connected, mode: hp.noiseMode,
                                                                                  battery: hp.battery, showsBattery: showsBattery)))
            if let text = AppPresence.menuBarText(battery: hp.battery, connected: hp.state == .connected, showsBattery: showsBattery) {
                Text(verbatim: text)
            }
        }
        .onAppear { AppPresence.openMainWindow = { openWindow(id: "main") } }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        MainActor.assumeIsolated { AppPresence.applyDockSetting() }
    }

    /// Opening the app again (Finder, Spotlight, Launchpad) shows the window: with no Dock icon this is
    /// the way in when macOS hides the menu bar item.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        MainActor.assumeIsolated { AppPresence.showMainWindow() }
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        MainActor.assumeIsolated {
            ListeningStats.shared.save()
            WidgetBridge.shared.appWillTerminate()
        }
    }
}
