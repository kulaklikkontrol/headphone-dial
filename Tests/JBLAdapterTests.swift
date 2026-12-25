// Test vectors: written by hand from docs/protocols/jbl.md ([JC] jbl-ctl, rev 0927c9f, jbl.py, MIT,
// read again 23.12.2026). They are derived from the source's frame builders: it publishes no raw capture
// lines. The adapter is EXPERIMENTAL and untested on hardware; the LE link is a fake transport.
import CoreBluetooth
import XCTest

@MainActor
final class FakeLETransport: LETransport {
    var onEvent: ((RFCOMMLink.Event) -> Void)?
    private(set) var opened: [String] = []
    private(set) var closes = 0
    private(set) var written: [[UInt8]] = []
    var writeResult = true
    func open(name: String) { opened.append(name) }
    func close() { closes += 1 }
    func write(_ bytes: [UInt8]) -> Bool { written.append(bytes); return writeResult }
}

@MainActor
final class JBLAdapterTests: XCTestCase {
    var host: FakeHost!
    var transport: FakeLETransport!
    var clock: ManualScheduler!

    override func setUp() {
        super.setUp()
        host = FakeHost()
        transport = FakeLETransport()
        clock = ManualScheduler()
    }

    func makeAdapter(name: String = "JBL LIVE 770NC") -> JBLAdapter {
        let device = FakeDevice()
        let identity = DeviceIdentity(name: name, address: device.address, vendorID: nil, productID: nil,
                                      serviceUUIDs: [KnownService.audioSink], isAudio: true)
        let clock = self.clock!
        return JBLAdapter(device: device, identity: identity, host: host,
                          makeBasic: { GenericBluetoothAdapter(device: device, identity: identity, host: $0,
                                                               routing: FakeRouting(), battery: FakeBattery(),
                                                               schedule: { _, _ in }, now: { Date() }) },
                          transport: transport, schedule: { clock.schedule($0, $1) })
    }

    // MARK: Frames ([JC] Çerçeve)

    func testFrameEncoding() {
        XCTAssertEqual(JBLAdapter.setNoiseMode(.anc).bytes, hexBytes("AA 91 07 10 01 01 02 00 03 00"))
        XCTAssertEqual(JBLAdapter.setNoiseMode(.ambient).bytes, hexBytes("AA 91 07 10 01 00 02 01 03 00"))
        XCTAssertEqual(JBLAdapter.setNoiseMode(.talkThru).bytes, hexBytes("AA 91 07 10 01 00 02 00 03 01"))
        XCTAssertEqual(JBLAdapter.setNoiseMode(.off).bytes, hexBytes("AA 91 01 13"))
        XCTAssertNil(JBLFrame(command: 0x91, data: Array(repeating: 0, count: 256)).bytes)
        XCTAssertEqual(JBLAdapter.reads.compactMap(\.bytes), ["AA 25 01 00", "AA 91 01 11", "AA A2 02 01 FF", "AA 9D 01 01",
                                                              "AA 9E 01 01", "AA A5 01 01", "AA 93 01 04"].map(hexBytes))
    }

    func testEqualizerEncoding() {
        let jazz = JBLPreset.all[1].bytes
        XCTAssertEqual(jazz.count, 4 + 15 + 100 + 1)
        // gain 4.0 = 00 00 80 40, 32 Hz = 00 00 00 42 (float32 LE)
        XCTAssertEqual(Array(jazz.prefix(29)), hexBytes("AA A2 74 00 03 01 00 00 00 00 30 00 00 00 00 00 00 00 00 0A 01 00 00 80 40 00 00 00 42"))
        XCTAssertEqual(jazz.last, 0x0A)
        XCTAssertTrue(JBLPreset.all.allSatisfy { $0.gains.count == 10 })
    }

    func testParseSplitAndGarbage() {
        var buf = hexBytes("00 13 AA 25 01 02 AA A2")
        XCTAssertEqual(JBLFrame.parseMany(&buf), [JBLFrame(command: 0x25, data: [0x02])])
        buf += hexBytes("02")
        XCTAssertEqual(JBLFrame.parseMany(&buf), [], "the EQ length has two bytes")
        buf += hexBytes("00 04 03 AA 00 02 9E 00")
        XCTAssertEqual(JBLFrame.parseMany(&buf), [JBLFrame(command: 0xA2, data: [0x04, 0x03]), JBLFrame(command: 0x00, data: [0x9E, 0x00])])
        XCTAssertTrue(buf.isEmpty)
        var junk = hexBytes("01 02 03")
        XCTAssertTrue(JBLFrame.parseMany(&junk).isEmpty)
        XCTAssertTrue(junk.isEmpty)
    }

    func testNoiseModeDecoding() {
        func mode(_ d: String) -> JBLNoiseMode? { JBLNoiseMode(frame: JBLFrame(command: 0x91, data: hexBytes(d))) }
        XCTAssertEqual(mode("12 01 01 02 00 03 00"), .anc)
        XCTAssertEqual(mode("12 01 00 02 00 03 01"), .talkThru)
        XCTAssertEqual(mode("12 01 00 02 00 03 00"), .off)
        XCTAssertNil(mode("12 01 01 02 01 03 00"), "two modes at once")
        XCTAssertNil(mode("01"))
        XCTAssertNil(mode(""))
        XCTAssertNil(JBLNoiseMode(frame: JBLFrame(command: 0xA2, data: hexBytes("12 01 01 02 00 03 00"))), "other command")
    }

    // MARK: Session

    private func openSession() -> JBLAdapter {
        let a = makeAdapter()
        a.adapter(a.basic, didChange: .connected)
        transport.onEvent?(.opened)
        return a
    }

    func testConnectedOpensLEAndReads() {
        let a = makeAdapter()
        a.adapter(a.basic, didChange: .connected)
        XCTAssertEqual(transport.opened, ["JBL LIVE 770NC"])
        a.adapter(a.basic, didChange: .connected)
        XCTAssertEqual(transport.opened.count, 1, "one LE session at a time")
        XCTAssertTrue(transport.written.isEmpty)
        transport.onEvent?(.opened)
        XCTAssertTrue(a.channelOpen)
        XCTAssertEqual(transport.written, JBLAdapter.reads.compactMap(\.bytes))
        XCTAssertTrue(a.switches.isEmpty, "nothing shown before it is reported")
        transport.onEvent?(.data(hexBytes("AA 25 04 00 00 00 55 AA 91 07 12 01 00 02 01 03 00 AA A2 02 00 04 03")))
        XCTAssertEqual(host.batteries.last?.main, 85)
        XCTAssertEqual(a.noiseMode, .ambient)
        XCTAssertEqual(a.presetSelection, 3)
        XCTAssertTrue(host.logs.contains { $0.contains("gürültü modu") })
        a.refreshStatus()
        XCTAssertEqual(transport.written.last, hexBytes("AA 25 01 00"))
    }

    func testControlsWriteAndShowTheReportedValue() {
        let a = openSession()
        transport.onEvent?(.data(hexBytes("AA 9D 03 02 00 03 AA 9E 02 02 01 AA A5 03 02 01 00 AA 93 02 05 01")))
        XCTAssertEqual(a.switches.map(\.isOn), [false, true, false, true])
        a.setSwitch(0x9D, true)
        XCTAssertEqual(transport.written.last, hexBytes("AA 9D 03 00 01 03"), "keeps the game mode")
        XCTAssertEqual(a.switches[0].isOn, false, "unchanged until reported")
        transport.onEvent?(.data(hexBytes("AA 00 02 9D 00")))
        XCTAssertEqual(transport.written.last, hexBytes("AA 9D 01 01"), "asks for the value after the acknowledgement")
        transport.onEvent?(.data(hexBytes("AA 9D 03 02 01 03")))
        XCTAssertEqual(a.switches[0].isOn, true)
        a.setSwitch(0x9E, false)
        XCTAssertEqual(transport.written.last, hexBytes("AA 9E 02 00 00"))
        a.setSwitch(0xA5, true)
        XCTAssertEqual(transport.written.last, hexBytes("AA A5 03 00 01 01"))
        a.setSwitch(0x93, false)
        XCTAssertEqual(transport.written.last, hexBytes("AA 93 02 03 00"))
        a.selectPreset(1)
        XCTAssertEqual(transport.written.last, JBLPreset.all[1].bytes)
        a.selectNoise(0)
        XCTAssertEqual(transport.written.last, hexBytes("AA 91 01 13"))

        let count = transport.written.count
        a.selectPreset(4); a.selectNoise(9); a.setSwitch(0x81, true); a.setSwitch(0x34, true)
        XCTAssertEqual(transport.written.count, count, "unknown values and commands are never sent")
        DiagnosticsLog.shared.reset()
        transport.onEvent?(.data(hexBytes("AA EE 02 91 00")))
        assertDiagnosticCode(.jbl, "PROTOCOL_ERROR(91)")
        a.disconnect()
        a.selectNoise(1)
        XCTAssertEqual(transport.written.count, count, "closed: nothing written")
    }

    func testBadAndUnknownFramesAreCountedNotApplied() {
        let a = openSession()
        transport.onEvent?(.data(hexBytes("AA 91 01 07")))   // not a state
        transport.onEvent?(.data(hexBytes("AA 77 01 01")))   // button event, not used
        transport.onEvent?(.data(hexBytes("AA 91")))         // partial, kept
        XCTAssertEqual(a.ignoredFrames, 2)
        XCTAssertNil(a.noiseMode)
        transport.onEvent?(.data(hexBytes("07 12 01 01 02 00 03 00")))
        XCTAssertEqual(a.noiseMode, .anc)
    }

    func testDataBeforeOpenIsIgnored() {
        let a = makeAdapter()
        a.adapter(a.basic, didChange: .connected)
        transport.onEvent?(.data(hexBytes("AA 91 07 12 01 01 02 00 03 00")))
        XCTAssertNil(a.noiseMode)
    }

    func testOpenTimeoutFallsBackToGenericLayer() {
        DiagnosticsLog.shared.reset()
        let a = makeAdapter()
        a.adapter(a.basic, didChange: .connected)
        clock.advance(JBLAdapter.openTimeout - 1)
        XCTAssertEqual(transport.closes, 0)
        clock.advance(1)
        XCTAssertEqual(transport.closes, 1)
        XCTAssertTrue(host.logs.contains { $0.contains("zaman aşımına uğradı; temel kontroller sürüyor") })
        assertDiagnosticCode(.jbl, "LE_TIMEOUT")
        XCTAssertFalse(a.channelOpen)
        a.refreshStatus()   // the generic layer still answers
        a.adapter(a.basic, didChange: .connected)
        XCTAssertEqual(transport.opened.count, 2, "a later connect tries again")
    }

    func testTimeoutAfterOpenDoesNothing() {
        let a = makeAdapter()
        a.adapter(a.basic, didChange: .connected)
        transport.onEvent?(.opened)
        clock.advance(JBLAdapter.openTimeout + 1)
        XCTAssertEqual(transport.closes, 0)
        XCTAssertTrue(a.channelOpen)
    }

    func testStaleTimeoutDoesNotCloseANewSession() {
        let a = makeAdapter()
        a.adapter(a.basic, didChange: .connected)
        a.adapter(a.basic, didChange: .disconnected(nil))
        XCTAssertEqual(transport.closes, 1)
        a.adapter(a.basic, didChange: .connected)
        clock.advance(JBLAdapter.openTimeout - 2)
        transport.onEvent?(.opened)
        clock.advance(5)
        XCTAssertEqual(transport.closes, 1)
        XCTAssertTrue(a.channelOpen)
    }

    func testLinkLossAndDisconnectCloseTheLESession() {
        let a = makeAdapter()
        a.adapter(a.basic, didChange: .connected)
        transport.onEvent?(.opened)
        transport.onEvent?(.closed("bağlantı koptu"))
        XCTAssertFalse(a.channelOpen)
        XCTAssertTrue(host.logs.contains { $0.contains("kanal kapandı: bağlantı koptu; temel kontroller sürüyor") })
        transport.onEvent?(.data(hexBytes("AA 91 07 12 01 01 02 00 03 00")))
        XCTAssertNil(a.noiseMode, "no frames after the link dropped")

        a.adapter(a.basic, didChange: .connected)
        XCTAssertEqual(transport.opened.count, 2, "reconnect opens again")
        transport.onEvent?(.opened)
        a.disconnect()
        XCTAssertFalse(a.channelOpen)
        XCTAssertEqual(transport.closes, 1)
        a.connectionLost()
        XCTAssertEqual(transport.closes, 1, "already closed")
    }

    func testBaseWritesGoThroughTheTransport() {
        let a = makeAdapter()
        XCTAssertTrue(a.link.write(hexBytes("AA 91 01 01")))
        XCTAssertEqual(transport.written, [hexBytes("AA 91 01 01")])
        transport.writeResult = false
        XCTAssertFalse(a.link.write(hexBytes("AA 91 01 02")))
    }

    // MARK: Routing

    func identity(_ name: String, isAudio: Bool = true) -> DeviceIdentity {
        DeviceIdentity(name: name, address: "11:22:33:44:55:66", vendorID: nil, productID: nil,
                       serviceUUIDs: [KnownService.audioSink], isAudio: isAudio)
    }

    // MARK: LE link decisions (pure helpers of LEControlLink, no CoreBluetooth objects)

    func testDiscoveryMatchesAdvertisedOrPeripheralName() {
        XCTAssertTrue(LEControlLink.discoveryMatches(peripheralName: nil, advertisedName: "JBL LIVE 770NC", deviceName: "JBL LIVE 770NC"),
                      "not connected over LE yet: the advertised name is enough")
        XCTAssertTrue(LEControlLink.discoveryMatches(peripheralName: "JBL LIVE 770NC", advertisedName: nil, deviceName: "JBL LIVE 770NC"))
        XCTAssertTrue(LEControlLink.discoveryMatches(peripheralName: "JBL LIVE 770NC LE", advertisedName: nil, deviceName: "JBL LIVE 770NC"))
        XCTAssertFalse(LEControlLink.discoveryMatches(peripheralName: "JBL TUNE 520BT", advertisedName: "JBL TUNE 520BT", deviceName: "JBL LIVE 770NC"))
        XCTAssertFalse(LEControlLink.discoveryMatches(peripheralName: nil, advertisedName: nil, deviceName: "JBL LIVE 770NC"))
    }

    func testOnlyNotifyOrIndicateCharacteristicsAreSubscribed() {
        XCTAssertEqual(LEControlLink.subscriptionTargets([.write]), [], "write-only: no passive read channel")
        XCTAssertEqual(LEControlLink.subscriptionTargets([.write, .writeWithoutResponse, .read]), [])
        XCTAssertEqual(LEControlLink.subscriptionTargets([.notify, .write]), [0])
        XCTAssertEqual(LEControlLink.subscriptionTargets([.write, .indicate]), [1])
        XCTAssertEqual(LEControlLink.subscriptionTargets([[.notify, .write], .read, .indicate]), [0, 2])
        XCTAssertEqual(LEControlLink.subscriptionTargets([]), [])
    }

    func testChannelOpensOnlyAfterASuccessfulSubscription() {
        struct SubscribeError: Error {}
        XCTAssertTrue(LEControlLink.subscriptionOpens(error: nil, isNotifying: true))
        XCTAssertFalse(LEControlLink.subscriptionOpens(error: nil, isNotifying: false))
        XCTAssertFalse(LEControlLink.subscriptionOpens(error: SubscribeError(), isNotifying: true))
        XCTAssertFalse(LEControlLink.subscriptionOpens(error: SubscribeError(), isNotifying: false))
    }

    func testRouting() {
        BrandSwitchFixture.withUnsetSwitches { routing() }
    }

    private func routing() {
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("JBL LIVE 770NC"), experimental: true), .jbl)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("JBL Live 770NC"), experimental: true), .jbl)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("JBL LIVE 770NC"), experimental: false), .generic)
        XCTAssertEqual(AdapterRegistry.macLayerKind(for: identity("JBL TUNE 520BT"), experimental: true), .generic,
                       "other JBL models: generic layer only")
        XCTAssertEqual(JBLAdapter.matchScore(identity("JBL LIVE 770NC", isAudio: false)), 0)
        XCTAssertEqual(SupportBadge.current(adapterKind: .jbl, isHardwareTested: false), .experimental)
    }

    func testOwnSwitchIsOffByDefaultAndNotInherited() {
        BrandSwitchFixture.assertOwnSwitch(.jbl, device: identity("JBL LIVE 770NC"), other: identity("Galaxy Buds Pro"))
    }
}
