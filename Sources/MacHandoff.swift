import CoreGraphics
import Foundation

/// Experimental, opt-in: hands non-Sony headphones between Macs without the user doing anything.
///
/// No Mac talks to another one. Each Mac with the option turned on follows two rules:
/// - in use (input in the last 2 minutes) and the headphones are free: page them quietly,
///   backing off 1 → 2 → 4 → 8 → 10 min while they do not answer (off, or held by another Mac);
/// - idle for 10 minutes with nothing playing or recording: let them go, so the Mac in use can take them.
/// If another device takes the headphones while this Mac is in use, this Mac does not page them back
/// (two Macs in use would trade them forever) until the user connects by hand, the Mac wakes from
/// sleep, or the user leaves this Mac for 10 minutes and comes back.
/// Sony headphones are never touched (their session has its own reconnect), and neither are
/// headphones the user disconnected by hand.
@MainActor
final class MacHandoff {
    nonisolated static let defaultsKey = "macHandoff"
    nonisolated static var isEnabled: Bool {
        get { UserDefaults.standard.bool(forKey: defaultsKey) }
        set { UserDefaults.standard.set(newValue, forKey: defaultsKey) }
    }

    /// The Mac counts as "in use" with keyboard/mouse input this recently.
    static let inUseWithin: TimeInterval = 120
    /// The Mac lets the headphones go after this long without input (and without audio).
    static let releaseAfterIdle: TimeInterval = 600
    static let baseInterval: TimeInterval = 60
    static let maxInterval: TimeInterval = 600
    /// After wake, Bluetooth needs a moment before a page can succeed.
    static let wakeDelay: TimeInterval = 5

    enum Status: Equatable {
        /// Sony session, demo, user disconnected, a connection in progress, no generic headphones…
        case notApplicable
        /// The selected generic headphones are not connected to this Mac.
        case free
        /// Connected to this Mac; `busy` while audio plays or the microphone records.
        case connected(busy: Bool)
    }

    enum Action: Equatable { case none, take, release }

    struct Environment {
        var isEnabled: () -> Bool = { MacHandoff.isEnabled }
        /// Seconds since the last keyboard/mouse input.
        var idleSeconds: () -> TimeInterval = MacHandoff.systemIdleSeconds
        var status: () -> Status
        var take: () -> Void
        var release: () -> Void
        var startTimer: AutoConnectJobs.StartTimer = AutoConnectJobs.runLoopTimer
    }

    private let env: Environment
    private var cancelTimer: (() -> Void)?
    /// Backoff between pages while the headphones are free.
    private(set) var interval = MacHandoff.baseInterval
    /// Another device took the headphones while this Mac was in use.
    private(set) var yielded = false
    /// How long the headphones have stayed on this Mac (nil: not connected at the last look);
    /// the backoff resets only once they stay.
    private var connectedFor: TimeInterval?
    private var nextDelay = MacHandoff.baseInterval
    var isRunning: Bool { cancelTimer != nil }

    init(_ env: Environment) { self.env = env }

    /// Starts or stops ticking to match the setting.
    func update() {
        if env.isEnabled() {
            if !isRunning { interval = Self.baseInterval; yielded = false; scheduleTick(after: Self.baseInterval) }
        } else {
            stop()
        }
    }

    func stop() {
        cancelTimer?()
        cancelTimer = nil
    }

    /// After wake (or the screen unlocking) look again soon, without the backoff.
    func wake() {
        guard env.isEnabled() else { return }
        interval = Self.baseInterval
        yielded = false
        scheduleTick(after: Self.wakeDelay)
    }

    /// The headphones dropped off this Mac without this Mac letting them go (another device took
    /// them, or they went off / out of range). While the Mac is in use, stop paging them.
    func connectionLost() {
        connectedFor = nil
        if env.isEnabled(), env.idleSeconds() < Self.inUseWithin { yielded = true }
    }

    /// The user connected by hand: follow the rules again from the start.
    func userConnected() {
        yielded = false
        interval = Self.baseInterval
    }

    /// One check; returns what it did (tests call this directly).
    @discardableResult
    func tick() -> Action {
        guard env.isEnabled() else { stop(); return .none }
        let action = decide(status: env.status(), idle: env.idleSeconds())
        switch action {
        case .take: env.take()
        case .release: env.release()
        case .none: break
        }
        scheduleTick(after: nextDelay)
        return action
    }

    /// The rules; adjusts the backoff.
    func decide(status: Status, idle: TimeInterval) -> Action {
        switch status {
        case .notApplicable:
            interval = Self.baseInterval
            connectedFor = nil
            nextDelay = Self.baseInterval
            return .none
        case .connected(let busy):
            yielded = false
            let held = connectedFor.map { $0 + nextDelay } ?? 0
            connectedFor = held
            if held >= Self.maxInterval { interval = Self.baseInterval }
            nextDelay = Self.baseInterval
            return !busy && idle >= Self.releaseAfterIdle ? .release : .none
        case .free:
            connectedFor = nil
            // The user left this Mac and came back: a new session, so the headphones may be taken again.
            if yielded && idle >= Self.releaseAfterIdle { yielded = false }
            nextDelay = interval
            guard idle < Self.inUseWithin, !yielded else { return .none }
            interval = min(interval * 2, Self.maxInterval)
            nextDelay = interval
            return .take
        }
    }

    private func scheduleTick(after delay: TimeInterval) {
        cancelTimer?()
        cancelTimer = env.startTimer(delay) { [weak self] in
            self?.cancelTimer = nil
            self?.tick()
        }
    }

    nonisolated static func systemIdleSeconds() -> TimeInterval {
        // kCGAnyInputEventType: any keyboard / mouse / trackpad event. Needs no permission.
        guard let any = CGEventType(rawValue: ~0) else { return 0 }
        return CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: any)
    }
}
