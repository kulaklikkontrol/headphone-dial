import CoreAudio
import Foundation

/// When the sound moved to the current output and when its volume last changed. Decides whether the
/// remembered volume of the headphones may still be put back (pure, tested).
struct OutputVolumeHistory {
    /// Right after the sound moved macOS sets the volume itself; later changes are the user's.
    static let settling: TimeInterval = 1.5
    /// Sound that has been here longer than this did not arrive with the present connection.
    static let fresh: TimeInterval = 30

    private(set) var output: AudioObjectID?
    private var movedAt: Date?          // nil: it was the output when the app started
    private var changedAt: Date?

    init(output: AudioObjectID? = nil) { self.output = output }

    mutating func moved(to device: AudioObjectID?, at date: Date) {
        guard device != output else { return }
        output = device
        movedAt = date
        changedAt = nil
    }

    mutating func volumeChanged(at date: Date) { changedAt = date }

    /// False when the volume in use is the user's: the sound was on the headphones before the app
    /// started or before their control channel reopened, or the volume was changed since it moved.
    func mayRestore(on target: AudioObjectID?, now: Date) -> Bool {
        guard let target, target == output else { return true }     // not there yet: the restore waits and watches
        guard let movedAt, now.timeIntervalSince(movedAt) < Self.fresh else { return false }
        return changedAt.map { $0.timeIntervalSince(movedAt) <= Self.settling } ?? true
    }
}

/// Follows the Mac's output and its volume, also when they are changed with the keyboard or in macOS.
@MainActor
final class OutputVolumeMonitor {
    struct Source {
        var output: () -> AudioObjectID?
        var observeOutput: (@escaping @MainActor () -> Void) -> (() -> Void)?
        var observeVolume: (AudioObjectID, @escaping @MainActor () -> Void) -> (() -> Void)?

        static let coreAudio = Source(output: { AudioDevices.defaultDevice(input: false) },
                                      observeOutput: { SystemVolume.observeOutput(change: $0) },
                                      observeVolume: { SystemVolume.observe(device: $0, change: $1) })
    }

    private let source: Source
    private let now: () -> Date
    private let changed: () -> Void
    private(set) var history: OutputVolumeHistory
    private var stopOutput: (() -> Void)?
    private var stopVolume: (() -> Void)?

    init(source: Source = .coreAudio, now: @escaping () -> Date = Date.init, changed: @escaping () -> Void) {
        self.source = source
        self.now = now
        self.changed = changed
        history = OutputVolumeHistory(output: source.output())
        watchVolume()
        stopOutput = source.observeOutput { [weak self] in self?.outputMoved() }
    }

    private func outputMoved() {
        let output = source.output()
        guard output != history.output else { return }
        history.moved(to: output, at: now())
        watchVolume()
        changed()
    }

    private func watchVolume() {
        stopVolume?()
        stopVolume = history.output.flatMap { device in
            source.observeVolume(device) { [weak self] in
                guard let self, self.history.output == device else { return }
                self.history.volumeChanged(at: self.now())
                self.changed()
            }
        }
    }
}
