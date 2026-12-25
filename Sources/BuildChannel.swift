import Foundation
import StoreKit

/// Where this copy of the app came from. Features that are not yet verified on hardware
/// (DSEE Extreme from the menu bar and keyboard, the hardware self-test) are shown only in
/// TestFlight builds, labelled "Deneysel"; the App Store build hides them.
enum BuildChannel: String, Equatable {
    case appStore, testFlight, local

    /// Developer override for local builds: `defaults write com.ruzgar.kulaklikkontrol experimentalFeatures -bool YES`.
    static let localOverrideKey = "experimentalFeatures"

    /// Experimental features are on in TestFlight, off in the App Store, opt-in when built locally.
    func showsExperimental(defaults: UserDefaults = .standard) -> Bool {
        switch self {
        case .testFlight: return true
        case .appStore: return false
        case .local:
            #if DEBUGPROBE
            return true
            #else
            return defaults.bool(forKey: Self.localOverrideKey)
            #endif
        }
    }

    /// Quick guess from the receipt on disk (no network, no sign-in prompt). Until the async
    /// check finishes an unknown receipt counts as App Store, so nothing experimental flashes up.
    static func fromReceipt(_ url: URL? = Bundle.main.appStoreReceiptURL,
                            exists: (URL) -> Bool = { FileManager.default.fileExists(atPath: $0.path) }) -> BuildChannel {
        guard let url, exists(url) else { return .local }
        return url.lastPathComponent == "sandboxReceipt" ? .testFlight : .appStore
    }

    static func from(_ environment: AppStore.Environment) -> BuildChannel {
        switch environment {
        case .sandbox: return .testFlight
        case .xcode: return .local
        default: return .appStore
        }
    }

    /// Signed App Store / TestFlight builds carry an AppTransaction whose environment tells the
    /// two apart. Local builds have no receipt; asking StoreKit there would show a sign-in sheet.
    static func detect() async -> BuildChannel {
        let guess = fromReceipt()
        guard guess != .local else { return .local }
        guard case .verified(let transaction) = try? await AppTransaction.shared else { return guess }
        return from(transaction.environment)
    }
}
