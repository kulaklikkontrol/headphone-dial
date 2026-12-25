import AppKit
import StoreKit

/// Asks for an App Store rating once the app has proven itself: after the fifth automatic switch
/// that actually landed (audio moved to the Mac / headphones taken over without the user doing
/// anything) or after successful use on three different days. Only while the headphones are
/// connected and never within `problemCooldown` of a disconnect or error. At most once per app
/// version, never in demo mode, no incentive; the standard StoreKit request still decides whether
/// the sheet appears (Apple's yearly limit). The menu also has a plain "rate on the App Store" link.
@MainActor
final class ReviewPrompt {
    static let shared = ReviewPrompt()

    /// Successful automatic switches that make the app eligible.
    static let threshold = 5
    /// Or: distinct days with a successful connection or switch.
    static let dayThreshold = 3
    /// A switch counts only if it lands this soon after it was started.
    static let landingWindow: TimeInterval = 45
    /// No request this soon after a disconnect or error.
    static let problemCooldown: TimeInterval = 10 * 60
    /// The app's "write a review" page in the Mac App Store.
    static let writeReviewURL = URL(string: "macappstore://apps.apple.com/app/id6833635897?action=write-review")!

    private enum Key {
        static let count = "review.autoSwitchCount"
        static let days = "review.successDays"
        static let promptedVersion = "review.promptedVersion"
    }

    private let defaults: UserDefaults
    private let version: String
    private let now: () -> Date
    private let request: @MainActor () -> Void
    private let history: AutoSwitchHistory
    private var pendingUntil: Date?
    private var pendingStart: (date: Date, kind: AutoSwitchRecord.Kind)?

    init(defaults: UserDefaults = .standard,
         version: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?",
         now: @escaping () -> Date = Date.init,
         request: @escaping @MainActor () -> Void = ReviewPrompt.storeRequest,
         history: AutoSwitchHistory? = nil) {
        self.defaults = defaults
        self.history = history ?? AutoSwitchHistory(defaults: defaults)
        self.version = version
        self.now = now
        self.request = request
    }

    var successfulSwitches: Int { defaults.integer(forKey: Key.count) }
    var successfulDays: Int { days.count }
    private var lastProblem: Date?

    private var days: [String] { defaults.stringArray(forKey: Key.days) ?? [] }

    private static let dayFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    /// The headphones connected and answered (or an automatic switch landed): today counts as a
    /// day of successful use.
    func successfulUse() {
        let today = Self.dayFormat.string(from: now())
        guard !days.contains(today) else { return }
        defaults.set(Array((days + [today]).suffix(Self.dayThreshold)), forKey: Key.days)
    }

    /// A disconnect or error: no request for `problemCooldown`.
    func problemOccurred() { lastProblem = now() }

    /// The app started a switch on its own (audio started on the Mac, Mac handoff took the headphones).
    func autoSwitchStarted(_ kind: AutoSwitchRecord.Kind = .macAudio) {
        closeExpiredSwitch()
        if let start = pendingStart { history.add(.init(date: start.date, kind: start.kind, seconds: nil, outcome: .noLanding)) }
        let date = now()
        pendingStart = (date, kind)
        pendingUntil = date.addingTimeInterval(Self.landingWindow)
    }

    /// Recent automatic switches for the hardware self-test report.
    var recentSwitches: [AutoSwitchRecord] {
        closeExpiredSwitch()
        return history.records
    }

    /// A switch that never landed inside the window is written down as such.
    private func closeExpiredSwitch() {
        guard let until = pendingUntil, now() > until, let start = pendingStart else { return }
        history.add(.init(date: start.date, kind: start.kind, seconds: nil, outcome: .noLanding))
        pendingStart = nil
        pendingUntil = nil
    }

    /// An automatic switch is waiting for evidence that it landed (checked before asking
    /// Bluetooth whether the Mac is the playing device).
    var isPending: Bool { pendingUntil != nil }

    /// Evidence that a switch landed. Counts only for a pending automatic switch, so manual
    /// connects and "play on Mac" clicks never count.
    func switchLanded() {
        guard let until = pendingUntil else { return }
        pendingUntil = nil
        let landedAt = now()
        if let start = pendingStart {
            pendingStart = nil
            history.add(.init(date: start.date, kind: start.kind, seconds: landedAt.timeIntervalSince(start.date),
                              outcome: landedAt <= until ? .landed : .late))
        }
        guard landedAt <= until else { return }
        defaults.set(successfulSwitches + 1, forKey: Key.count)
        successfulUse()
    }

    var isEligible: Bool {
        (successfulSwitches >= Self.threshold || successfulDays >= Self.dayThreshold)
            && defaults.string(forKey: Key.promptedVersion) != version
    }

    /// Called when the user opens the menu: the app is in front then, not in the middle of a switch.
    /// `connected` is false while searching, connecting or disconnected. `using` is the SwiftUI
    /// `requestReview` action of the view that asks.
    @discardableResult
    func requestIfEligible(isDemo: Bool, connected: Bool, using action: (() -> Void)? = nil) -> Bool {
        guard !isDemo, connected, isEligible else { return false }
        if let lastProblem, now().timeIntervalSince(lastProblem) < Self.problemCooldown { return false }
        defaults.set(version, forKey: Key.promptedVersion)
        (action ?? request)()
        return true
    }

    /// StoreKit's standard request outside SwiftUI.
    static func storeRequest() {
        guard let controller = NSApp.keyWindow?.contentViewController ?? NSApp.windows.first?.contentViewController else { return }
        AppStore.requestReview(in: controller)
    }
}
