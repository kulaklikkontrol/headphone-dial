// Test vectors: written by hand on 25.11.2026 from docs/protocols/technics.md ([TAZ]
// technics-az100-windows-app, rev fe4ce85, docs/PROTOCOL.md, MIT). They follow the documented
// frame layout (05 · type · length u16 LE · id u16 LE · data); none of them is a capture from a real
// AZ100. The adapter is EXPERIMENTAL and untested on hardware.
// SAFETY lock: id 65 (factory reset) and id 90 (LE Audio switch, wipes pairings) must never be
// written, whatever the earbuds answer and whatever is called. Every test below that writes checks it.
import XCTest

/// Frames built by hand from [TAZ] "Çerçeve" (length = id + data, see the adapter's assumption).
enum AZ100Vector {
    static let getModel = "05 5A 02 00 00 00"                 // [TAZ] Model kapısı: GetModelId (id 0)
    static let modelA0 = "05 5B 04 00 00 00 A0 00"            // model 0x00A0 (LE)
    static let modelA3 = "05 5B 04 00 00 00 A3 00"            // model 0x00A3, last allowed
    static let modelA4 = "05 5B 04 00 00 00 A4 00"            // outside 0xA0...0xA3
    static let getANC = "05 5A 02 00 0A 00"                   // [TAZ] ANC GET id 10
    static let ancReply = "05 5B 05 00 0A 00 01 32 14"        // ANC, nc 50, ambient 20
    static let getMultipoint = "05 5A 02 00 32 00"            // [TAZ] Multipoint get id 50
    static let multipointOn = "05 5B 03 00 32 00 01"
    static let getLeft = "05 5A 03 00 D6 0C 00"               // [TAZ] Pil: id 3286 (0x0CD6) [rol 0]
    static let leftReply = "05 5B 04 00 D6 0C 00 50"          // left 80 %
    static let getRight = "05 5A 03 00 D6 0C 01"              // role 1
    static let rightReply = "05 5B 04 00 D6 0C 01 4B"         // right 75 %
    static let getCase = "05 5A 02 00 40 00"                  // [TAZ] Pil: kutu id 64
    static let caseReply = "05 5B 03 00 40 00 3C"             // case 60 %
    static let setAmbient = "05 5A 05 00 0B 00 02 0A 28"      // [TAZ] ANC SET id 11: ambient, nc 10, amb 40
    static let factoryReset = "05 5A 02 00 41 00"             // id 65: must never be produced
    static let leAudio = "05 5A 02 00 5A 00"                  // id 90: must never be produced
}

@MainActor
final class TechnicsAdapterTests: XCTestCase {

    // MARK: Forbidden ids (65, 90)

    func testForbiddenIDsAreExactly65And90() {
        XCTAssertEqual(TechnicsRaceFrame.forbiddenIDs, [65, 90])
    }

    func testEncoderRefusesForbiddenIDsOverTheWholeIDSpace() {
        for raw in 0...Int(UInt16.max) {
            let id = UInt16(raw)
            let forbidden = id == 65 || id == 90
            XCTAssertEqual(TechnicsRaceFrame.makeRequest(id: id) == nil, forbidden, "id \(id)")
            for type in [TechnicsRaceFrame.request, TechnicsRaceFrame.response, TechnicsRaceFrame.notification] {
                XCTAssertEqual(TechnicsRaceFrame(type: type, id: id, data: [0x01]).bytes == nil, forbidden, "id \(id)")
            }
            let out = TechnicsAdapter.outgoing(TechnicsRaceFrame(type: TechnicsRaceFrame.request, id: id))
            XCTAssertEqual(out != nil, TechnicsAdapter.sendableIDs.contains(id), "id \(id)")
            if let out { XCTAssertFalse(TechnicsRaceFrame.forbiddenIDs.contains(TechnicsRaceFrame.id(of: out)!)) }
        }
    }

    func testSendableIDsAreTheDocumentedOnesOnly() {
        XCTAssertEqual(TechnicsAdapter.sendableIDs, [0, 10, 11, 50, 51, 64, 3286])
        XCTAssertTrue(TechnicsAdapter.sendableIDs.isDisjoint(with: TechnicsRaceFrame.forbiddenIDs))
        XCTAssertNil(TechnicsAdapter.outgoing(TechnicsRaceFrame(type: TechnicsRaceFrame.request, id: 65)))
        XCTAssertNil(TechnicsAdapter.outgoing(TechnicsRaceFrame(type: TechnicsRaceFrame.request, id: 90)))
        XCTAssertNil(TechnicsAdapter.outgoing(TechnicsRaceFrame(type: TechnicsRaceFrame.response, id: 10)), "only requests go out")
    }

    func testForbiddenIDsNeverWrittenUnderRandomSessions() {
        var rng = SplitMix(seed: 0x7EC5)
        let replies = [AZ100Vector.modelA0, AZ100Vector.modelA4, AZ100Vector.ancReply, AZ100Vector.multipointOn,
                       AZ100Vector.leftReply, AZ100Vector.rightReply, AZ100Vector.caseReply,
                       "05 5B 02 00 41 00", "05 5D 02 00 41 00", "05 5B 02 00 5A 00", "05 5D 03 00 5A 00 01",
                       "05 5B 04 00 00 00 41 00", "05 5B 04 00 00 00 5A 00"].map(hexBytes)
        for _ in 0..<200 {
            let host = FakeHost()
            let a = makeAdapter(host: host)
            var written: [[UInt8]] = []
            a.link.writeOverride = { written.append($0); return true }
            a.handleLink(.opened)
            for _ in 0..<60 {
                switch rng.next() % 10 {
                case 0: a.refreshStatus()
                case 1: a.setNoiseControl(TechnicsNoiseControl(mode: .ambient, ncLevel: 1, ambientLevel: 100)!)
                case 2: a.setMultipoint(rng.next() % 2 == 0)
                case 3: a.handleLink(.closed(nil)); a.handleLink(.opened)
                case 8: clock.advance(TechnicsAdapter.responseTimeout)   // timeouts and give-up
                case 4:   // random bytes, sometimes starting like a frame
                    let n = Int(rng.next() % 12)
                    var junk = (0..<n).map { _ in UInt8(truncatingIfNeeded: rng.next()) }
                    if rng.next() % 2 == 0 { junk.insert(0x05, at: 0) }
                    a.handleLink(.data(junk))
                default:   // a reply to whatever is in flight, or a stray one
                    if rng.next() % 3 == 0, let req = a.inFlight {
                        a.handleLink(.data(TechnicsRaceFrame(type: TechnicsRaceFrame.response, id: req.id,
                                                              data: req.data + [UInt8(rng.next() % 120)]).bytes!))
                    } else {
                        a.handleLink(.data(replies[Int(rng.next() % UInt64(replies.count))]))
                    }
                }
            }
            for w in written {
                let id = TechnicsRaceFrame.id(of: w)
                XCTAssertNotNil(id)
                XCTAssertFalse(TechnicsRaceFrame.forbiddenIDs.contains(id ?? 65), "wrote \(VendorLayerAdapter.hex(w))")
                XCTAssertTrue(TechnicsAdapter.sendableIDs.contains(id ?? 65))
                XCTAssertNotEqual(w, hexBytes(AZ100Vector.factoryReset))
                XCTAssertNotEqual(w, hexBytes(AZ100Vector.leAudio))
            }
        }
    }

    // MARK: Frames

    func testRequestEncoding() {
        XCTAssertEqual(TechnicsRaceFrame.makeRequest(id: TechnicsRaceFrame.ID.getModelID)?.bytes, hexBytes(AZ100Vector.getModel))
        XCTAssertEqual(TechnicsAdapter.readRequests.map(\.bytes),
                       [AZ100Vector.getANC, AZ100Vector.getMultipoint, AZ100Vector.getLeft, AZ100Vector.getRight,
                        AZ100Vector.getCase].map(hexBytes))
        let set = TechnicsRaceFrame.makeRequest(id: TechnicsRaceFrame.ID.setANC,
                                                data: TechnicsNoiseControl(mode: .ambient, ncLevel: 10, ambientLevel: 40)!.data)
        XCTAssertEqual(set?.bytes, hexBytes(AZ100Vector.setAmbient))
    }

    func testParseSplitGarbageAndBadHeaders() {
        var buf = hexBytes("00 FF 05") + hexBytes("05 77 02 00 00 00") + hexBytes("05 5B 01 00 00")   // garbage, bad type, len < 2
        buf += hexBytes(AZ100Vector.ancReply)
        buf += hexBytes(AZ100Vector.caseReply).prefix(4)
        let f = TechnicsRaceFrame.parseMany(&buf)
        XCTAssertEqual(f, [TechnicsRaceFrame(type: TechnicsRaceFrame.response, id: 10, data: [0x01, 0x32, 0x14])])
        XCTAssertEqual(buf, Array(hexBytes(AZ100Vector.caseReply).prefix(4)), "partial frame kept for the next read")
        buf += hexBytes(AZ100Vector.caseReply).dropFirst(4)
        XCTAssertEqual(TechnicsRaceFrame.parseMany(&buf), [TechnicsRaceFrame(type: TechnicsRaceFrame.response, id: 64, data: [0x3C])])
        XCTAssertTrue(buf.isEmpty)
    }

    func testNoiseControlLevels() {
        XCTAssertNil(TechnicsNoiseControl(mode: .anc, ncLevel: 0, ambientLevel: 50))
        XCTAssertNil(TechnicsNoiseControl(mode: .anc, ncLevel: 50, ambientLevel: 101))
        XCTAssertNil(TechnicsNoiseControl(data: [0x03, 0x10, 0x10]), "unknown mode")
        XCTAssertNil(TechnicsNoiseControl(data: [0x01, 0x10]))
        XCTAssertEqual(TechnicsNoiseControl(data: hexBytes("01 32 14")), TechnicsNoiseControl(mode: .anc, ncLevel: 50, ambientLevel: 20))
    }

    // MARK: Session (fake transport)

    var clock = ManualScheduler()

    func makeAdapter(host: FakeHost, name: String = "Technics EAH-AZ100", battery: FakeBattery? = nil) -> TechnicsAdapter {
        let battery = battery ?? FakeBattery()
        let device = FakeDevice()
        let identity = DeviceIdentity(name: name, address: device.address, vendorID: nil, productID: nil,
                                      serviceUUIDs: [KnownService.audioSink], isAudio: true)
        let a = TechnicsAdapter(device: device, identity: identity, host: host,
                                makeBasic: { GenericBluetoothAdapter(device: device, identity: identity, host: $0,
                                                                     routing: FakeRouting(), battery: battery,
                                                                     schedule: { _, _ in }, now: { Date() }) },
                                openChannel: { _, _ in })
        let clock = self.clock
        a.schedule = { clock.schedule($0, $1) }
        return a
    }

    func testFullReadSequenceAfterModelGate() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        XCTAssertEqual(written, [hexBytes(AZ100Vector.getModel)], "only the model is asked before the gate")
        for r in [AZ100Vector.modelA0, AZ100Vector.ancReply, AZ100Vector.multipointOn,
                  AZ100Vector.leftReply, AZ100Vector.rightReply, AZ100Vector.caseReply] {
            a.handleLink(.data(hexBytes(r)))
        }
        XCTAssertEqual(written, [AZ100Vector.getModel, AZ100Vector.getANC, AZ100Vector.getMultipoint,
                                 AZ100Vector.getLeft, AZ100Vector.getRight, AZ100Vector.getCase].map(hexBytes))
        XCTAssertTrue(a.modelGatePassed)
        XCTAssertEqual(a.modelID, 0xA0)
        XCTAssertEqual(a.noiseControl, TechnicsNoiseControl(mode: .anc, ncLevel: 50, ambientLevel: 20))
        XCTAssertEqual(a.multipoint, true)
        XCTAssertEqual(host.batteries.last, BatteryLevels(main: nil, left: 80, right: 75, caseLevel: 60))
        XCTAssertNil(a.inFlight)
    }

    func testUnknownModelWritesNothingElse() {
        for reply in [AZ100Vector.modelA4, "05 5B 03 00 00 00 A0", "05 5B 04 00 00 00 A0 01"] {   // A4, short, 0x01A0
            let host = FakeHost()
            let a = makeAdapter(host: host)
            var written: [[UInt8]] = []
            a.link.writeOverride = { written.append($0); return true }
            a.handleLink(.opened)
            a.handleLink(.data(hexBytes(reply)))
            a.refreshStatus()
            XCTAssertEqual(a.setNoiseControl(TechnicsNoiseControl(mode: .anc, ncLevel: 50, ambientLevel: 50)!), [])
            XCTAssertEqual(a.setMultipoint(true), [])
            a.handleLink(.data(hexBytes(AZ100Vector.leftReply)))
            XCTAssertEqual(written, [hexBytes(AZ100Vector.getModel)], reply)
            XCTAssertFalse(a.modelGatePassed)
            XCTAssertTrue(host.batteries.allSatisfy { $0.left == nil }, "no vendor battery without the gate")
        }
        let a = makeAdapter(host: FakeHost())
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(AZ100Vector.modelA3)))
        XCTAssertTrue(a.modelGatePassed, "0xA3 is inside the gate")
    }

    func testNoReplyBeforeTheTimeoutMeansNothingMoreIsSent() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(AZ100Vector.modelA0)))
        XCTAssertEqual(written.count, 2)
        for _ in 0..<5 { a.refreshStatus() }   // the ANC request is not answered yet
        clock.advance(TechnicsAdapter.responseTimeout - 1)
        XCTAssertEqual(written.count, 2, "one request at a time; a silent device is not flooded")
        a.handleLink(.data(hexBytes(AZ100Vector.leftReply)))   // reply to something not asked
        XCTAssertEqual(written.count, 2)
        XCTAssertEqual(a.inFlight?.id, TechnicsRaceFrame.ID.getANC)
    }

    // MARK: Reply timeout (manual clock)

    func testUnansweredRequestTimesOutAndTheNextGoesOut() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(AZ100Vector.modelA0)))
        clock.advance(TechnicsAdapter.responseTimeout)
        XCTAssertEqual(a.inFlight?.id, TechnicsRaceFrame.ID.getMultipoint, "ANC dropped, multipoint asked")
        XCTAssertEqual(written.last, hexBytes(AZ100Vector.getMultipoint))
        XCTAssertEqual(a.missedReplies, 1)
        assertDiagnosticCode(.technics, "TIMEOUT")
        a.handleLink(.data(hexBytes(AZ100Vector.multipointOn)))
        XCTAssertEqual(a.missedReplies, 0)
        XCTAssertEqual(a.multipoint, true)
        XCTAssertEqual(written.last, hexBytes(AZ100Vector.getLeft))
    }

    func testUnansweredModelGateClosesTheChannelWithoutAnyOtherWrite() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        clock.advance(TechnicsAdapter.responseTimeout)
        XCTAssertNil(a.inFlight, "the model request is dropped")
        XCTAssertEqual(written, [hexBytes(AZ100Vector.getModel)], "nothing is asked without the gate")
        a.refreshStatus()
        clock.advance(TechnicsAdapter.responseTimeout * 10)
        XCTAssertEqual(written.count, 1)
        XCTAssertFalse(a.modelGatePassed)
    }

    func testSilentHeadphonesCloseTheVendorChannel() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(AZ100Vector.modelA0)))   // ANC, multipoint, 3 batteries queued
        for _ in 0..<TechnicsAdapter.maxMissedReplies { clock.advance(TechnicsAdapter.responseTimeout) }
        XCTAssertTrue(a.gaveUp)
        XCTAssertFalse(a.channelOpen)
        XCTAssertNil(a.inFlight)
        XCTAssertTrue(host.logs.contains { $0.contains("istek yanıtsız kaldı") })
        let count = written.count
        a.refreshStatus()
        XCTAssertEqual(a.setMultipoint(true), [])
        clock.advance(60)
        XCTAssertEqual(written.count, count, "nothing more is sent")
        XCTAssertTrue(written.allSatisfy { !TechnicsRaceFrame.forbiddenIDs.contains(TechnicsRaceFrame.id(of: $0)!) })
    }

    func testBatteryFallsBackToMacOSWhenTheVendorLayerEnds() {
        let ends: [(String, @MainActor (TechnicsAdapter, ManualScheduler) -> Void)] = [
            ("closed", { a, _ in a.handleLink(.closed("bağlantı koptu")) }),
            ("disconnect", { a, _ in a.disconnect() }),
            ("lost", { a, _ in a.connectionLost() }),
            ("deactivate", { a, _ in a.deactivate() }),
            ("disconnected", { a, _ in a.adapter(a.basic, didChange: .disconnected(nil)) }),
            ("timeout", { a, clock in
                a.refreshStatus()   // battery requests in flight, never answered
                for _ in 0..<TechnicsAdapter.maxMissedReplies { clock.advance(TechnicsAdapter.responseTimeout) }
            }),
        ]
        for (name, end) in ends {
            clock = ManualScheduler()
            let host = FakeHost()
            let mac = FakeBattery()
            mac.levels = BatteryLevels(main: nil, left: 40, right: 45, caseLevel: nil)
            let a = makeAdapter(host: host, battery: mac)
            a.link.writeOverride = { _ in true }
            a.connect()   // generic layer connects and reads macOS's battery
            XCTAssertEqual(host.batteries.last, mac.levels, name)
            a.handleLink(.opened)
            for r in [AZ100Vector.modelA0, AZ100Vector.ancReply, AZ100Vector.multipointOn,
                      AZ100Vector.leftReply, AZ100Vector.rightReply, AZ100Vector.caseReply] { a.handleLink(.data(hexBytes(r))) }
            XCTAssertEqual(host.batteries.last, BatteryLevels(main: nil, left: 80, right: 75, caseLevel: 60),
                           "\(name): the headphones' numbers win while the channel lives")
            end(a, clock)
            XCTAssertEqual(host.batteries.last, mac.levels, "\(name): back to macOS's battery, no stale vendor numbers")
            XCTAssertNil(a.left, name)
            XCTAssertNil(a.vendorBattery.flatMap { $0.isEmpty ? nil : $0 }, name)
        }
    }

    func testRefreshAsksBatteriesOnceTheReadsAreDone() {
        let a = makeAdapter(host: FakeHost())
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.refreshStatus()
        XCTAssertTrue(written.isEmpty, "closed channel: nothing")
        a.handleLink(.opened)
        for r in [AZ100Vector.modelA0, AZ100Vector.ancReply, AZ100Vector.multipointOn,
                  AZ100Vector.leftReply, AZ100Vector.rightReply, AZ100Vector.caseReply] { a.handleLink(.data(hexBytes(r))) }
        written = []
        a.refreshStatus()
        a.refreshStatus()
        XCTAssertEqual(written, [hexBytes(AZ100Vector.getLeft)], "no duplicate while one is in flight")
    }

    func testBadRepliesAreIgnored() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(AZ100Vector.modelA0)))
        a.handleLink(.data(hexBytes("05 5B 05 00 0A 00 01 00 14")))   // nc level 0: invalid, but answers id 10
        XCTAssertNil(a.noiseControl)
        a.handleLink(.data(hexBytes("05 5B 03 00 32 00 07")))         // multipoint 7: invalid
        XCTAssertNil(a.multipoint)
        a.handleLink(.data(hexBytes("05 5B 04 00 D6 0C 01 50")))      // answers role 1 while role 0 was asked
        a.handleLink(.data(hexBytes("05 5B 04 00 D6 0C 01 C8")))      // 200 %
        XCTAssertNil(a.left)
        XCTAssertNil(a.right)
        a.handleLink(.data(hexBytes("05 5D 04 00 34 12 01 02")))      // unknown notification
        a.handleLink(.data([0x05, 0x5B, 0xFF]))                       // truncated header, kept
        XCTAssertEqual(written.count, 6, "bad but matching replies still advance the queue")
        XCTAssertTrue(written.allSatisfy { !TechnicsRaceFrame.forbiddenIDs.contains(TechnicsRaceFrame.id(of: $0)!) })
    }

    func testNotificationUpdatesAfterGate() {
        let a = makeAdapter(host: FakeHost())
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes("05 5D 05 00 0A 00 02 0A 28")))   // before the gate: ignored
        XCTAssertNil(a.noiseControl)
        a.handleLink(.data(hexBytes(AZ100Vector.modelA0)))
        a.handleLink(.data(hexBytes("05 5D 05 00 0A 00 02 0A 28")))
        XCTAssertEqual(a.noiseControl, TechnicsNoiseControl(mode: .ambient, ncLevel: 10, ambientLevel: 40))
    }

    func testSetCommandsAfterGate() {
        let a = makeAdapter(host: FakeHost())
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        for r in [AZ100Vector.modelA0, AZ100Vector.ancReply, AZ100Vector.multipointOn,
                  AZ100Vector.leftReply, AZ100Vector.rightReply, AZ100Vector.caseReply] { a.handleLink(.data(hexBytes(r))) }
        written = []
        let sent = a.setNoiseControl(TechnicsNoiseControl(mode: .ambient, ncLevel: 10, ambientLevel: 40)!)
        XCTAssertEqual(sent, [hexBytes(AZ100Vector.setAmbient)])
        XCTAssertEqual(written, sent, "the set command is written, not only returned")
        a.handleLink(.data(hexBytes("05 5B 05 00 0B 00 02 0A 28")))
        XCTAssertEqual(a.noiseControl?.mode, .ambient)
        a.setMultipoint(false)
        XCTAssertEqual(written.last, hexBytes("05 5A 03 00 33 00 00"))   // [TAZ] Multipoint set id 51
    }

    func testDisconnectStopsWritesAndReopenRestartsAtTheGate() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        var written: [[UInt8]] = []
        a.link.writeOverride = { written.append($0); return true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(AZ100Vector.modelA0)))
        a.handleLink(.closed("bağlantı koptu"))
        XCTAssertFalse(a.channelOpen)
        XCTAssertTrue(host.logs.contains { $0.contains("temel kontroller sürüyor") })
        let before = written.count
        a.refreshStatus()
        XCTAssertEqual(a.setMultipoint(true), [])
        XCTAssertEqual(written.count, before)
        a.handleLink(.opened)
        XCTAssertFalse(a.modelGatePassed, "a new session must pass the gate again")
        XCTAssertEqual(written.last, hexBytes(AZ100Vector.getModel))
        a.disconnect()
        XCTAssertFalse(a.channelOpen)
    }

    func testBadBytesAndAShortModelReplyAreParseErrors() {
        DiagnosticsLog.shared.reset()
        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.link.writeOverride = { _ in true }
        a.handleLink(.opened)
        a.handleLink(.data(hexBytes(AZ100Vector.modelA0)))
        XCTAssertTrue(DiagnosticsLog.shared.snapshot.failures.isEmpty, "clean frames record no error")
        a.handleLink(.data(hexBytes("00 FF") + hexBytes(AZ100Vector.ancReply)))
        XCTAssertEqual(DiagnosticsLog.shared.snapshot.failures.map(\.code), ["PARSE"], "two stray bytes, the frame after them still parses")
        XCTAssertTrue(DiagnosticsLog.shared.snapshot.failures[0].detail.contains("2"))

        DiagnosticsLog.shared.reset()
        let b = makeAdapter(host: FakeHost())
        b.link.writeOverride = { _ in true }
        b.handleLink(.opened)
        b.handleLink(.data(hexBytes("05 5B 03 00 00 00 A0")))   // model reply with one data byte
        assertDiagnosticCode(.technics, "PARSE")
        XCTAssertFalse(b.modelGatePassed)
    }

    func testFailedWriteIsLogged() {
        let host = FakeHost()
        let a = makeAdapter(host: host)
        a.link.writeOverride = { _ in false }
        a.handleLink(.opened)
        XCTAssertTrue(host.logs.contains { $0.contains("yazılamadı") })
    }

    // MARK: Routing

    func identity(_ name: String, services: Set<String> = [KnownService.audioSink], isAudio: Bool = true) -> DeviceIdentity {
        DeviceIdentity(name: name, address: "11:22:33:44:55:66", vendorID: nil, productID: nil, serviceUUIDs: services, isAudio: isAudio)
    }

    func testRouting() {
        BrandSwitchFixture.withUnsetSwitches { routing() }
    }

    private func routing() {
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("EAH-AZ100"), experimental: true), .technics)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("EAH-AZ100"), experimental: false), .generic)
        XCTAssertEqual(TechnicsAdapter.matchScore(identity("EAH-AZ100", services: [TechnicsAdapter.serviceUUID])), 60)
        XCTAssertEqual(TechnicsAdapter.matchScore(identity("EAH-AZ80", services: [TechnicsAdapter.serviceUUID])), 0,
                       "the RACE UUID alone is shared by other Airoha products")
        XCTAssertEqual(TechnicsAdapter.matchScore(identity("EAH-AZ100", isAudio: false)), 0)
        XCTAssertEqual(SupportBadge.current(adapterKind: .technics, isHardwareTested: false), .experimental)
        XCTAssertTrue(AdapterRegistry.probedServices.contains(TechnicsAdapter.serviceUUID))
    }

    func testOwnSwitchIsOffByDefaultAndNotInherited() {
        BrandSwitchFixture.assertOwnSwitch(.technics, device: identity("EAH-AZ100"), other: identity("JBL LIVE 770NC"))
    }
}

/// Deterministic generator for the replay tests.
struct SplitMix {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}
