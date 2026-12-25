import Foundation

/// Delayed automatic connections, one lane per adapter family.
///
/// Sony's reconnects (2.5 s after macOS reports the headset, 5 s after the control channel drops)
/// and the generic adapter's 1.5 s connect used to share one timer, so a notification from other
/// headphones could silently replace a pending Sony reconnect. Now:
/// - a Sony job replaces a pending generic job (Sony headphones take over, as before);
/// - a generic notification never replaces a pending Sony job;
/// - an explicit device choice cancels everything that was pending.
@MainActor
final class AutoConnectJobs {
    enum Lane: Hashable { case sony, generic }

    /// Starts a one-shot timer and returns its cancel action. Tests swap in a manual clock.
    typealias StartTimer = @MainActor (TimeInterval, @escaping @MainActor () -> Void) -> () -> Void

    private let startTimer: StartTimer
    private var pending: [Lane: (id: Int, cancel: () -> Void)] = [:]
    private var nextID = 0

    init(startTimer: @escaping StartTimer = AutoConnectJobs.runLoopTimer) {
        self.startTimer = startTimer
    }

    func isPending(_ lane: Lane) -> Bool { pending[lane] != nil }

    /// Schedules `job` on `lane`, replacing that lane's previous job.
    /// Returns false (and schedules nothing) for a generic job while a Sony job is pending.
    @discardableResult
    func schedule(_ lane: Lane, after delay: TimeInterval, _ job: @escaping @MainActor () -> Void) -> Bool {
        if lane == .generic, isPending(.sony) { return false }
        cancel(lane)
        if lane == .sony { cancel(.generic) }
        nextID += 1
        let id = nextID
        let cancel = startTimer(delay) { [weak self] in
            guard let self, self.pending[lane]?.id == id else { return }
            self.pending[lane] = nil
            job()
        }
        pending[lane] = (id, cancel)
        return true
    }

    func cancel(_ lane: Lane) {
        pending.removeValue(forKey: lane)?.cancel()
    }

    func cancelAll() {
        cancel(.sony)
        cancel(.generic)
    }

    static func runLoopTimer(_ delay: TimeInterval, _ body: @escaping @MainActor () -> Void) -> () -> Void {
        let timer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { _ in
            MainActor.assumeIsolated { body() }
        }
        return { timer.invalidate() }
    }
}
