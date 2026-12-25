import Foundation

/// Acknowledged control traffic for one RFCOMM session. The controller owns the transport
/// and creates a new protocol conversation each time that transport is reopened.
@MainActor
final class SonyCommandLane {
    private var sequence: UInt8 = 0
    private var waiting = false
    private var queued: [SonyRequest] = []
    private var stopTimer: (() -> Void)?
    private var repeated = false
    private var timerGeneration = 0
    private var missedAcknowledgements = 0
    /// The same sequence bit was sent more than once, so it can be acknowledged more than once; only
    /// the first acknowledgement may release the next request.
    private var mayGetRepeatedAcknowledgement = false
    var startTimer: AutoConnectJobs.StartTimer = AutoConnectJobs.runLoopTimer
    var send: ((SonyFrame) -> Bool)?
    var log: ((String) -> Void)?
    var stalled: (() -> Void)?
    var livenessProbe: (() -> SonyRequest?)?

    /// Grows whenever the lane starts over; what had not been acknowledged by then is gone.
    private(set) var resets = 0

    /// Everything asked for has gone out and was acknowledged.
    var isIdle: Bool { !waiting && queued.isEmpty }

    func enqueue(_ requests: [SonyRequest]) {
        for request in requests {
            if let index = queued.firstIndex(where: { $0.key == request.key }) {
                queued[index] = request
            } else {
                queued.append(request)
            }
        }
        sendNext()
    }

    func acknowledge(nextSequence: UInt8) {
        if mayGetRepeatedAcknowledgement, nextSequence == sequence { return }
        mayGetRepeatedAcknowledgement = repeated
        repeated = false
        sequence = nextSequence
        missedAcknowledgements = 0
        stopWaiting()
        sendNext()
    }

    func reset() {
        resets += 1
        stopWaiting()
        queued.removeAll()
        repeated = false
        mayGetRepeatedAcknowledgement = false
        sequence = 0
        missedAcknowledgements = 0
    }

    private func sendNext() {
        guard !waiting, !queued.isEmpty else { return }
        transmit(queued.removeFirst())
    }

    /// What goes out while the last request has no acknowledgement. The headphones may have received
    /// it, and then take the next frame, which carries the same sequence bit, for a repeat: they
    /// acknowledge and drop it. So only a read goes out here, and queued commands wait for the
    /// acknowledgement. Settings are never sent twice.
    private func readAfterMiss(of request: SonyRequest) -> SonyRequest? {
        if missedAcknowledgements == 1, request.isRead { return request }
        let probe = livenessProbe?()
        if let probe, probe != request { return probe }
        // The probe itself got no answer: try another read, which stays queued because it may be dropped.
        return queued.first(where: \.isRead) ?? probe
    }

    private func transmit(_ request: SonyRequest) {
        waiting = true
        let generation = timerGeneration
        guard send?(SonyFrame(kind: request.kind, sequence: sequence, payload: request.payload)) == true else {
            stalled?()
            return
        }
        guard waiting, generation == timerGeneration else { return }
        stopTimer = startTimer(1.5) { [weak self] in
            guard let self, self.waiting, self.timerGeneration == generation else { return }
            self.stopWaiting()
            self.missedAcknowledgements += 1
            self.log?(L("Sony komutu: onay zaman aşımı"))
            if self.missedAcknowledgements >= 3 {
                self.stalled?()
            } else if let read = self.readAfterMiss(of: request) {
                self.repeated = true
                self.transmit(read)
            } else {
                self.sendNext()
            }
        }
    }

    private func stopWaiting() {
        waiting = false
        timerGeneration &+= 1
        stopTimer?()
        stopTimer = nil
    }
}
