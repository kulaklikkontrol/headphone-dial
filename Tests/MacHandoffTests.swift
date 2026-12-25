import XCTest

/// Experimental Mac handoff (1.3): take free headphones while the Mac is in use, let them go when it is idle.
@MainActor
final class MacHandoffTests: XCTestCase {
    var enabled = true
    var idle: TimeInterval = 0
    var status: MacHandoff.Status = .free
    var takes = 0
    var releases = 0
    var timers: [(delay: TimeInterval, body: @MainActor () -> Void, cancelled: Bool)] = []

    override func setUp() async throws {
        enabled = true; idle = 0; status = .free; takes = 0; releases = 0; timers = []
    }

    func makeHandoff() -> MacHandoff {
        MacHandoff(.init(
            isEnabled: { [unowned self] in self.enabled },
            idleSeconds: { [unowned self] in self.idle },
            status: { [unowned self] in self.status },
            take: { [unowned self] in self.takes += 1 },
            release: { [unowned self] in self.releases += 1 },
            startTimer: { [unowned self] delay, body in
                let i = self.timers.count
                self.timers.append((delay, body, false))
                return { [unowned self] in self.timers[i].cancelled = true }
            }))
    }

    var liveTimers: [TimeInterval] { timers.filter { !$0.cancelled }.map(\.delay) }

    func fireLast() {
        guard let i = timers.lastIndex(where: { !$0.cancelled }) else { return XCTFail("no timer") }
        timers[i].cancelled = true
        timers[i].body()
    }

    func testTakesFreeHeadphonesWhileMacIsInUse() {
        let h = makeHandoff()
        XCTAssertEqual(h.tick(), .take)
        XCTAssertEqual(takes, 1)
    }

    func testDoesNotTakeWhileMacIsIdle() {
        let h = makeHandoff()
        idle = MacHandoff.inUseWithin
        XCTAssertEqual(h.tick(), .none)
        XCTAssertEqual(takes, 0)
    }

    func testBacksOffWhileHeadphonesDoNotAnswer() {
        let h = makeHandoff()
        h.update()
        XCTAssertEqual(liveTimers, [MacHandoff.baseInterval])
        var delays: [TimeInterval] = []
        for _ in 0..<5 {
            fireLast()
            delays.append(liveTimers.last ?? 0)
        }
        XCTAssertEqual(delays, [120, 240, 480, 600, 600])
        XCTAssertEqual(takes, 5)
        XCTAssertEqual(liveTimers.count, 1, "one timer at a time")
    }

    func testBackoffResetsOnlyOnceTheHeadphonesStay() {
        let h = makeHandoff()
        h.tick(); h.tick()
        XCTAssertEqual(h.interval, 240)
        status = .connected(busy: true)
        h.tick()
        XCTAssertEqual(h.interval, 240, "a short visit does not reset the backoff")
        XCTAssertEqual(liveTimers.last, MacHandoff.baseInterval, "connected: look every minute")
        for _ in 0..<Int(MacHandoff.maxInterval / MacHandoff.baseInterval) { h.tick() }
        XCTAssertEqual(h.interval, MacHandoff.baseInterval)
    }

    func testDoesNotTakeBackWhatAnotherDeviceTookWhileInUse() {
        let h = makeHandoff()
        status = .connected(busy: true)
        h.tick()
        h.connectionLost()
        status = .free
        XCTAssertTrue(h.yielded)
        for _ in 0..<10 { XCTAssertEqual(h.tick(), .none) }
        XCTAssertEqual(takes, 0)
    }

    func testTurningOnStartsFresh() {
        enabled = false
        let h = makeHandoff()
        h.connectionLost()
        XCTAssertFalse(h.yielded, "losses while off are not recorded")
        enabled = true
        h.update()
        h.connectionLost()
        h.stop()
        h.update()
        XCTAssertFalse(h.yielded, "turning it on again starts fresh")
    }

    func testLossWhileIdleDoesNotYield() {
        let h = makeHandoff()
        idle = MacHandoff.inUseWithin
        h.connectionLost()
        XCTAssertFalse(h.yielded)
        idle = 0
        status = .free
        XCTAssertEqual(h.tick(), .take)
    }

    func testYieldEndsOnHandConnectWakeOrNewSession() {
        let h = makeHandoff()
        status = .free
        h.connectionLost()
        h.userConnected()
        XCTAssertEqual(h.tick(), .take, "hand connect")

        h.connectionLost()
        h.wake()
        XCTAssertFalse(h.yielded, "sleep and wake")

        h.connectionLost()
        idle = MacHandoff.releaseAfterIdle
        XCTAssertEqual(h.tick(), .none)
        idle = 0
        XCTAssertEqual(h.tick(), .take, "the user left this Mac and came back")

        h.connectionLost()
        status = .connected(busy: false)
        h.tick()
        XCTAssertFalse(h.yielded, "back on this Mac")
    }

    /// Two Macs in use, headphones that follow whoever paged last (the review's ping-pong).
    func testTwoMacsInUseTradeTheHeadphonesAtMostOnce() {
        final class World {
            var now: TimeInterval = 0
            var owner: Int? = 0
            var playing = true
            var idle: [TimeInterval] = [0, 0]
            var timers: [(at: TimeInterval, mac: Int, body: @MainActor () -> Void, live: Bool)] = []
            var macs: [MacHandoff] = []
            var handovers = 0
        }
        let w = World()
        for i in 0..<2 {
            w.macs.append(MacHandoff(.init(
                isEnabled: { true },
                idleSeconds: { w.idle[i] },
                status: { w.owner == i ? .connected(busy: w.playing) : .free },
                take: {
                    guard w.owner != i else { return }
                    let previous = w.owner
                    w.owner = i
                    w.handovers += 1
                    if let p = previous { w.macs[p].connectionLost() }
                },
                release: { if w.owner == i { w.owner = nil } },
                startTimer: { delay, body in
                    let k = w.timers.count
                    w.timers.append((w.now + delay, i, body, true))
                    return { w.timers[k].live = false }
                })))
        }
        w.macs.forEach { $0.update() }
        while let k = w.timers.indices.filter({ w.timers[$0].live }).min(by: { w.timers[$0].at < w.timers[$1].at }),
              w.timers[k].at <= 3600 {
            w.now = w.timers[k].at
            w.timers[k].live = false
            w.timers[k].body()
        }
        XCTAssertLessThanOrEqual(w.handovers, 1, "no ping-pong within an hour")
        XCTAssertEqual(w.owner, 1)
        XCTAssertTrue(w.macs[0].yielded)

        // The second Mac's user walks away: it lets go after 10 idle minutes and the first Mac,
        // whose user also came back after a break, takes them.
        w.playing = false
        w.idle = [MacHandoff.releaseAfterIdle, MacHandoff.releaseAfterIdle]
        w.macs[1].tick()
        XCTAssertNil(w.owner)
        w.macs[0].tick()
        w.idle[0] = 0
        w.macs[0].tick()
        XCTAssertEqual(w.owner, 0)
    }

    func testReleasesWhenIdleAndSilent() {
        let h = makeHandoff()
        status = .connected(busy: false)
        idle = MacHandoff.releaseAfterIdle
        XCTAssertEqual(h.tick(), .release)
        XCTAssertEqual(releases, 1)
    }

    func testKeepsHeadphonesWhileAudioPlaysOrMacInUse() {
        let h = makeHandoff()
        status = .connected(busy: true)
        idle = MacHandoff.releaseAfterIdle * 3
        XCTAssertEqual(h.tick(), .none, "a film without mouse input keeps the headphones")
        status = .connected(busy: false)
        idle = MacHandoff.releaseAfterIdle - 1
        XCTAssertEqual(h.tick(), .none)
        XCTAssertEqual(releases, 0)
    }

    func testLeavesSonyAndHandDisconnectAlone() {
        let h = makeHandoff()
        status = .notApplicable
        XCTAssertEqual(h.tick(), .none)
        idle = MacHandoff.releaseAfterIdle
        XCTAssertEqual(h.tick(), .none)
        XCTAssertEqual(takes + releases, 0)
    }

    func testOffByDefaultAndStopsWhenTurnedOff() {
        let h = makeHandoff()
        enabled = false
        h.update()
        XCTAssertTrue(liveTimers.isEmpty)
        XCTAssertEqual(h.tick(), .none)
        XCTAssertEqual(takes, 0)
        enabled = true
        h.update()
        XCTAssertTrue(h.isRunning)
        enabled = false
        h.update()
        XCTAssertFalse(h.isRunning)
        XCTAssertTrue(liveTimers.isEmpty)
        UserDefaults.standard.removeObject(forKey: MacHandoff.defaultsKey)
        XCTAssertFalse(MacHandoff.isEnabled, "opt-in")
    }

    func testWakeChecksSoonWithoutBackoff() {
        let h = makeHandoff()
        h.tick(); h.tick(); h.tick()
        h.wake()
        XCTAssertEqual(liveTimers, [MacHandoff.wakeDelay])
        XCTAssertEqual(h.interval, MacHandoff.baseInterval)
        enabled = false
        timers = []
        h.wake()
        XCTAssertTrue(liveTimers.isEmpty)
    }

    func testIdleSecondsReadable() {
        XCTAssertGreaterThanOrEqual(MacHandoff.systemIdleSeconds(), 0)
    }
}

/// Quiet pages (no "Connecting…" screen, no error) and the controller's handoff status.
@MainActor
final class QuietConnectTests: XCTestCase {
    func makeAdapter(_ device: FakeDevice, _ host: FakeHost, _ clock: ManualScheduler) -> GenericBluetoothAdapter {
        GenericBluetoothAdapter(device: device, identity: DeviceIdentity(name: "Acme Buds", address: device.address, isAudio: true),
                                host: host, routing: FakeRouting(), battery: FakeBattery(),
                                schedule: { delay, body in clock.schedule(delay, body) }, now: { clock.now })
    }

    func testQuietConnectSucceedsWithoutConnectingState() {
        let device = FakeDevice(); device.connectsAfterPolls = 3
        let host = FakeHost(); let clock = ManualScheduler()
        let g = makeAdapter(device, host, clock)
        g.connectQuietly()
        XCTAssertEqual(device.opens, 1)
        XCTAssertTrue(host.states.isEmpty, "no Connecting… screen")
        device.isConnectedNow = true
        clock.advance(GenericBluetoothAdapter.pollInterval)
        XCTAssertEqual(host.states, [.connected])
        XCTAssertTrue(g.connected)
    }

    func testQuietConnectTimesOutSilently() {
        let device = FakeDevice(); device.connectsAfterPolls = nil
        let host = FakeHost(); let clock = ManualScheduler()
        let g = makeAdapter(device, host, clock)
        g.connectQuietly()
        clock.advance(GenericBluetoothAdapter.quietConnectTimeout + 1)
        for _ in 0..<40 { clock.advance(GenericBluetoothAdapter.pollInterval) }
        XCTAssertTrue(host.states.isEmpty, "no error when another Mac holds the headphones")
        XCTAssertEqual(clock.pendingCount, 0)
        XCTAssertFalse(g.connected)
    }

    func testQuietConnectSkipsWhenConnected() {
        let device = FakeDevice()
        let host = FakeHost(); let clock = ManualScheduler()
        let g = makeAdapter(device, host, clock)
        g.connect()
        XCTAssertTrue(g.connected)
        g.connectQuietly()
        XCTAssertEqual(device.opens, 1)
    }

    func testControllerHandoffStatus() {
        let f = SonySession()
        let hp = f.controller
        XCTAssertEqual(hp.handoffStatus(), .notApplicable, "Sony session is never touched")
        let device = FakeDevice(); device.connectsAfterPolls = nil
        let routing = FakeRouting()
        let g = GenericBluetoothAdapter(device: device, identity: DeviceIdentity(name: "Acme Buds", address: device.address, isAudio: true),
                                        host: hp, routing: routing, battery: FakeBattery(),
                                        schedule: { _, _ in }, now: Date.init)
        hp.use(g)
        hp.state = .disconnected(nil)
        XCTAssertEqual(hp.handoffStatus(), .free)
        hp.state = .connecting
        XCTAssertEqual(hp.handoffStatus(), .notApplicable)
        device.isConnectedNow = true
        g.connect()
        guard case .connected = hp.handoffStatus() else { return XCTFail("\(hp.handoffStatus())") }
        hp.disconnect()
        XCTAssertEqual(hp.handoffStatus(), .notApplicable, "a hand disconnect stops the handoff")
    }
}

final class AudioFormTests: XCTestCase {
    func testClassify() {
        XCTAssertEqual(AudioForm.classify(name: "Galaxy Buds2 Pro", minorClass: 1), .earbuds)
        XCTAssertEqual(AudioForm.classify(name: "Nothing Ear (2)", minorClass: nil), .earbuds)
        XCTAssertEqual(AudioForm.classify(name: "Nothing Ear", minorClass: nil), .earbuds)
        XCTAssertEqual(AudioForm.classify(name: "AirPods Pro", minorClass: 1), .earbuds)
        XCTAssertEqual(AudioForm.classify(name: "Bose QC45", minorClass: 6), .headphones)
        XCTAssertEqual(AudioForm.classify(name: "Headphone (1)", minorClass: 6), .headphones)
        XCTAssertEqual(AudioForm.classify(name: "Heartbeat", minorClass: nil), .headphones, "'ear' only as a whole word")
        XCTAssertEqual(AudioForm.classify(name: "JBL Flip 6", minorClass: nil), .speaker)
        XCTAssertEqual(AudioForm.classify(name: "Living Room", minorClass: 5), .speaker)
        XCTAssertEqual(AudioForm.classify(name: "Car", minorClass: 8), .speaker)
        XCTAssertEqual(AudioForm.speaker.symbol, "hifispeaker")
        XCTAssertEqual(DeviceIdentity(name: "Acme Buds", address: "", isAudio: true).audioForm, .earbuds)
    }
}
