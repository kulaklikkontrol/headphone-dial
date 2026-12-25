// Test vectors, read 2026-12-23, not recorded on this project's own hardware (docs/protocols):
//   JBL Tune: frames from davedumto/Hush, rev 2a93958, Apache-2.0 (author's captures and test file).
//   QCY MeloBuds Pro: packets from allansomensi/qcyx, rev e3094f3, MIT (docs/protocol, captured).
//   Bose QC35: packets from AlxLifanov/bose-utility-python, rev 6260fbc, MIT (PROTOCOL.md, observed).
//   realme Buds Air7 Pro: written by hand from the layout in rahul19305/realme-buds-control, rev 4f67c98,
//   MIT; the source publishes no raw capture lines.
import CoreBluetooth
import XCTest

@MainActor
final class NewBrandAdapterTests: XCTestCase {
    private var host: FakeHost!
    private var clock: ManualScheduler!
    private var written: [[UInt8]] = []

    override func setUp() {
        super.setUp()
        host = FakeHost()
        clock = ManualScheduler()
        written = []
    }

    private func identity(_ name: String, vendor: UInt16? = nil, product: UInt16? = nil, isAudio: Bool = true) -> DeviceIdentity {
        DeviceIdentity(name: name, address: "11:22:33:44:55:66", vendorID: vendor, productID: product,
                       serviceUUIDs: [KnownService.audioSink], isAudio: isAudio)
    }

    private typealias Make<A> = (BluetoothDeviceHandle, DeviceIdentity, AdapterHost, (AdapterHost) -> GenericBluetoothAdapter,
                                 @escaping (BluetoothDeviceHandle, RFCOMMLink) -> Void) -> A

    private func basic(_ device: FakeDevice, _ id: DeviceIdentity) -> (AdapterHost) -> GenericBluetoothAdapter {
        { GenericBluetoothAdapter(device: device, identity: id, host: $0, routing: FakeRouting(),
                                  battery: FakeBattery(), schedule: { _, _ in }, now: { Date() }) }
    }

    private func open<A: VendorSessionAdapter>(_ make: Make<A>, _ name: String) -> A {
        let device = FakeDevice()
        let id = identity(name)
        let a = make(device, id, host, basic(device, id), { _, _ in })
        let clock = self.clock!
        a.schedule = { clock.schedule($0, $1) }
        a.link.writeOverride = { [weak self] (bytes: [UInt8]) -> Bool in
            MainActor.assumeIsolated { self?.written.append(bytes) }
            return true
        }
        a.handleLink(.opened)
        return a
    }

    private func rx(_ a: VendorLayerAdapter, _ hex: String) { a.handleLink(.data(hexBytes(hex))) }

    // MARK: JBL Tune

    func testTuneFramesSplitAndPacked() {
        var buf = hexBytes("00 05 5A 03 00 D6 0C 00 05 5A 03 00 09 00 00 05 5A 02 00 0B 00 05 5C 06 00 01 09 05 00")
        XCTAssertEqual(RACEFrame.parseMany(&buf).map(\.id), [0x0CD6, 0x0009, 0x000B])
        buf += hexBytes("00 0A")
        XCTAssertEqual(RACEFrame.parseMany(&buf), [RACEFrame(kind: .event, id: 0x0901, payload: [5, 0, 0, 0x0A])])
        XCTAssertTrue(buf.isEmpty)
    }

    func testTuneModesFollowTheEventNotTheAcknowledgement() {
        let a = open(JBLTuneAdapter.init(device:identity:host:makeBasic:openChannel:), "JBL TUNE770NC")
        XCTAssertEqual(written, [hexBytes("05 5A 03 00 D6 0C 00")])
        rx(a, "05 5D 05 00 D6 0C 00 00 00")
        XCTAssertNil(host.batteries.last?.main, "0 is not trusted")
        rx(a, "05 5D 05 00 D6 0C 00 00 46")
        XCTAssertEqual(host.batteries.last?.main, 70)
        rx(a, "05 5C 06 00 01 09 05 00 00 01")
        XCTAssertEqual(a.noiseSelection, 0x01)

        let expected = [0x0A: "05 5A 06 00 06 0E 00 0A 0A 04", 0x01: "05 5A 06 00 06 0E 00 0A 01 00",
                        0x09: "05 5A 06 00 06 0E 00 0A 09 04", 0x00: "05 5A 04 00 06 0E 00 0B"]
        for (mode, frame) in expected {
            let before = a.noiseSelection
            a.selectNoise(mode)
            XCTAssertEqual(written.last, hexBytes(frame))
            rx(a, "05 5B 03 00 06 0E 00")
            XCTAssertEqual(a.noiseSelection, before, "acknowledged, not applied yet")
            rx(a, "05 5C 06 00 01 09 05 00 00 " + String(format: "%02X", mode))
            XCTAssertEqual(a.noiseSelection, mode)
        }
        let count = written.count
        a.selectNoise(7)
        a.setSwitch(0x15, true)
        XCTAssertEqual(written.count, count, "unknown mode; the limiter was captured on the 670NC only")
        XCTAssertTrue(a.switches.isEmpty)
    }

    /// Read once on connecting, the level of the morning stayed all day and no low battery alert came.
    func testTuneBatteryIsReadAgain() {
        let a = open(JBLTuneAdapter.init(device:identity:host:makeBasic:openChannel:), "JBL TUNE670NC")
        rx(a, "05 5D 05 00 D6 0C 00 00 46")
        written = []
        a.refreshStatus()
        XCTAssertEqual(written, [hexBytes("05 5A 03 00 D6 0C 00")])
        rx(a, "05 5D 05 00 D6 0C 00 00 14")
        XCTAssertEqual(host.batteries.last?.main, 20)
    }

    /// The Headphones tab showed the active mode, the Sound tab marked none.
    func testEveryNoiseChoiceHasAModeForTheSoundTab() {
        func check<A: VendorSessionAdapter & BrandControls>(_ make: Make<A>, _ name: String) {
            let a = open(make, name)
            XCTAssertFalse(a.noiseChoices.isEmpty, name)
            for c in a.noiseChoices { XCTAssertNotNil(a.brandMode(c.id), "\(name): \(c.title)") }
            XCTAssertNil(a.brandMode(-1), name)
        }
        check(JBLTuneAdapter.init(device:identity:host:makeBasic:openChannel:), "JBL TUNE770NC")
        check(RealmeAdapter.init(device:identity:host:makeBasic:openChannel:), "realme Buds Air 5")
        let hp = HeadphoneController()
        let tune = open(JBLTuneAdapter.init(device:identity:host:makeBasic:openChannel:), "JBL TUNE770NC")
        hp.use(tune)
        XCTAssertNil(hp.brandCurrentMode)
        rx(tune, "05 5C 06 00 01 09 05 00 00 0A")
        XCTAssertEqual(hp.brandCurrentMode, .ambient)
        rx(tune, "05 5C 06 00 01 09 05 00 00 09")
        XCTAssertEqual(hp.brandCurrentMode, .extra("TalkThru"))
    }

    func testTuneLimiterStateIsUnknownUntilTheReplyRepeatsIt() {
        let a = open(JBLTuneAdapter.init(device:identity:host:makeBasic:openChannel:), "JBL TUNE670NC")
        XCTAssertEqual(a.switches.count, 1)
        XCTAssertNil(a.switches[0].isOn)
        a.setSwitch(0x15, true)
        XCTAssertEqual(written.last, hexBytes("05 5A 03 00 15 00 01"))
        XCTAssertNil(a.switches[0].isOn)
        rx(a, "05 5B 04 00 15 00 00 01")
        XCTAssertEqual(a.switches[0].isOn, true)
        a.disconnect()
        XCTAssertTrue(a.switches.isEmpty)
    }

    // MARK: realme

    private func realme(_ op: UInt8, _ type: UInt8, _ seq: UInt8, _ payload: [UInt8]) -> [UInt8] {
        RealmeFrame(operation: op, type: type, sequence: seq, payload: payload).bytes
    }

    func testRealmeFrames() {
        XCTAssertEqual(realme(0x06, 0x01, 1, []), hexBytes("AA 07 00 00 06 01 01 00 00"))
        XCTAssertEqual(realme(0x04, 0x04, 2, [1, 1, 8]), hexBytes("AA 0A 00 00 04 04 02 03 00 01 01 08"))
        let long = RealmeFrame(operation: 0x0D, type: 0x81, sequence: 3, payload: Array(repeating: 7, count: 200))
        XCTAssertEqual(Array(long.bytes.prefix(3)), [0xAA, 0xCF, 0x01], "207 in the two byte form")
        var buf = [0x01, 0xAA, 0x02] + long.bytes + realme(0x06, 0x01, 4, []).dropLast()
        XCTAssertEqual(RealmeFrame.parseMany(&buf), [long])
        buf += [0x00]
        XCTAssertEqual(RealmeFrame.parseMany(&buf).map(\.sequence), [4])
    }

    func testRealmeReadsThenWritesAndReadsBack() {
        let a = open(RealmeAdapter.init(device:identity:host:makeBasic:openChannel:), "realme Buds Air7 Pro")
        XCTAssertEqual(written.count, 1, "one request at a time")
        a.handleLink(.data(realme(0x06, 0x81, 9, [0, 1, 1, 50])))
        XCTAssertNil(host.batteries.last?.left, "another sequence number is not our reply")
        a.handleLink(.data(realme(0x06, 0x81, written[0][6], [0, 3, 1, 90, 2, 80, 3, 0])))
        XCTAssertEqual(host.batteries.last, BatteryLevels(left: 90, right: 80))
        XCTAssertEqual(Array(written[1][4...]), [0x0C, 0x01, 2, 2, 0, 1, 1])
        a.handleLink(.data(realme(0x0C, 0x81, written[1][6], [0, 1, 1, 0x20])))
        XCTAssertEqual(a.noiseSelection, 0x20)
        XCTAssertEqual(Array(written[2][9...]), [4, 0x1B, 0x06, 0x11, 0x04], "LHDC is not touched")
        XCTAssertTrue(a.switches.isEmpty)
        a.handleLink(.data(realme(0x0D, 0x81, written[2][6], [0, 3, 0x1B, 1, 0x06, 0, 0x18, 1])))
        XCTAssertEqual(a.switches.map(\.id), [0x1B, 0x06])
        XCTAssertEqual(a.switches.map(\.isOn), [true, false])

        a.selectNoise(0x02)
        XCTAssertEqual(Array(written[3][4...5]) + Array(written[3][9...]), [0x04, 0x04, 1, 1, 0x02])
        a.handleLink(.data(realme(0x04, 0x84, written[3][6], [0])))
        XCTAssertEqual(a.noiseSelection, 0x20, "unchanged until it is reported")
        a.handleLink(.data(realme(0x0C, 0x81, written[4][6], [0, 1, 1, 0x02])))
        XCTAssertEqual(a.noiseSelection, 0x02)
        a.handleLink(.data(realme(0x04, 0x02, 0x50, [3, 1, 1, 1]) + realme(0x04, 0x02, 0x51, [5, 1])))
        XCTAssertEqual(a.noiseSelection, 0x01)
        XCTAssertEqual(a.switches.last?.isOn, true)

        let count = written.count
        a.setSwitch(0x18, false); a.setSwitch(0x11, true); a.selectNoise(3)
        XCTAssertEqual(written.count, count, "LHDC, unreported features and unknown modes are never written")
        a.setSwitch(0x06, false)
        XCTAssertEqual(Array(written[count][4...5]) + Array(written[count][9...]), [0x03, 0x04, 0x06, 0x00])
    }

    // MARK: Bose QC35

    func testQC35ChecksTheProductThenReadsAndWrites() {
        let a = open(BoseQC35Adapter.init(device:identity:host:makeBasic:openChannel:), "Bose QC35")
        XCTAssertEqual(written, [hexBytes("00 01 01 00")])
        rx(a, "00 01 03 05 31 2E 30 2E 34")
        XCTAssertEqual(written.last, hexBytes("00 03 01 00"))
        rx(a, "00 03 03 03 40 0C 01")
        rx(a, "02 02 03 01 64")
        XCTAssertEqual(host.batteries.last?.main, 100)
        rx(a, "00 05 03 05 33 2E 30 2E 33")
        XCTAssertTrue(a.noiseChoices.isEmpty)
        a.selectNoise(1)
        XCTAssertEqual(written.last, hexBytes("01 06 01 00"), "nothing is written before the level was read")
        rx(a, "01 06 03 02 01 0B")
        XCTAssertEqual(a.noiseSelection, 1)
        XCTAssertEqual(a.noiseChoices.map(\.id), [1, 3, 0])
        for (level, frame) in [(0, "01 06 02 01 00"), (1, "01 06 02 01 01"), (3, "01 06 02 01 03")] {
            a.selectNoise(level)
            XCTAssertEqual(written.last, hexBytes(frame))
            rx(a, "01 06 03 02 " + String(format: "%02X", level) + " 0B")
            XCTAssertEqual(a.noiseSelection, level)
        }
        let count = written.count
        a.selectNoise(2)
        XCTAssertEqual(written.count, count)
        XCTAssertTrue(written.allSatisfy { !["00 06", "00 07", "04 09"].map(hexBytes).contains(Array($0.prefix(2))) }, "no address or serial number")
    }

    func testQC35OldFirmwareAndOtherProducts() {
        let old = open(BoseQC35Adapter.init(device:identity:host:makeBasic:openChannel:), "Bose QC35")
        for r in ["00 01 03 01 31", "00 03 03 03 40 0C 01", "02 02 03 01 50", "00 05 03 05 31 2E 30 2E 36", "01 06 04 01 04"] { rx(old, r) }
        XCTAssertTrue(old.noiseChoices.isEmpty, "firmware 1.0.6 has no noise function")
        XCTAssertTrue(old.channelOpen)

        written = []
        let other = open(BoseQC35Adapter.init(device:identity:host:makeBasic:openChannel:), "Bose QC35")
        rx(other, "00 01 03 01 31")
        rx(other, "00 03 03 03 40 20 01")
        rx(other, "01 06 03 02 01 0B")
        other.refreshStatus()
        other.selectNoise(0)
        XCTAssertEqual(written.count, 2, "another product: nothing but the two questions")
    }

    func testRecordOrder() {
        XCTAssertEqual(RFCOMMLink.recordOrder(["Wireless iAP", nil, "SPP Dev", ""], preferred: ["SPP Dev", nil]), [2, 1, 3])
        XCTAssertEqual(RFCOMMLink.recordOrder(["Headset", "Airoha_APP"], preferred: ["Airoha_APP"]), [1])
        XCTAssertEqual(RFCOMMLink.recordOrder([nil], preferred: ["Airoha_APP"]), [])
    }

    // MARK: QCY

    private func openQCY() -> (QCYAdapter, FakeLETransport) {
        let device = FakeDevice(), id = identity("QCY MeloBuds Pro"), transport = FakeLETransport(), clock = self.clock!
        let a = QCYAdapter(device: device, identity: id, host: host, makeBasic: basic(device, id),
                           transport: transport, schedule: { clock.schedule($0, $1) })
        a.adapter(a.basic, didChange: .connected)
        transport.onEvent?(.opened)
        return (a, transport)
    }

    private static let state = "ff 30 2c 04 00 01 01 01 08 03 24 24 0f 09 01 02 17 03 03 02 00 10 01 00 16 01 32 04 01 02 23 01 00 24 01 00 1f 02 05 00 1d 02 08 0f 19 04 57 51 30 30"

    func testQCYStatePacketAndBattery() {
        let (a, t) = openQCY()
        XCTAssertTrue(t.written.isEmpty, "the link reads the two characteristics itself")
        rx(a, Self.state)
        XCTAssertEqual(a.noiseSelection, 0x030200)
        XCTAssertEqual(a.switches.map(\.isOn), [false, false])
        rx(a, "DA 50 00")
        XCTAssertEqual(host.batteries.last, BatteryLevels(left: 90, right: 80), "charging bit removed, no case level")
        XCTAssertNil(QCYFrame(parsing: hexBytes("FF 05 17 03 02 00")))
        XCTAssertNil(QCYFrame(parsing: hexBytes("FF 03 17 03 02")), "block longer than the frame")
    }

    func testQCYNoiseNeedsTheConfirmation() {
        let (a, t) = openQCY()
        rx(a, Self.state)
        a.selectNoise(0x020000)
        XCTAssertEqual(t.written, [hexBytes("FF 05 17 03 02 00 00")])
        rx(a, "FF 05 17 03 02 00 00")
        XCTAssertEqual(a.noiseSelection, 0x030200, "the echo is not a confirmation")
        clock.advance(8)
        rx(a, "FF 03 28 01 01")
        XCTAssertEqual(a.noiseSelection, 0x020000)
        a.selectNoise(0x010500)
        rx(a, "FF 05 17 03 01 05 00")
        rx(a, "FF 03 28 01 00")
        XCTAssertEqual(a.noiseSelection, 0x020000, "refused")
        XCTAssertEqual(a.noiseChoices.count, 19)
        XCTAssertEqual(Set(a.noiseChoices.map(\.id)).count, 19)
        a.selectNoise(0x030107)
        XCTAssertEqual(t.written.count, 2, "outside the confirmed levels")
    }

    func testQCYSwitches() {
        let (a, t) = openQCY()
        a.setSwitch(0x2C, true)
        XCTAssertTrue(t.written.isEmpty, "not reported yet")
        rx(a, Self.state)
        a.setSwitch(0x2C, true)
        XCTAssertEqual(t.written, ["FF 05 2C 03 01 01 01", "FF 03 FE 01 2C"].map(hexBytes))
        XCTAssertEqual(a.switches[0].isOn, false)
        rx(a, "FF 06 2C 04 01 01 01 00")
        XCTAssertEqual(a.switches[0].isOn, true)
        a.setSwitch(0x09, true)
        XCTAssertEqual(Array(t.written.suffix(2)), ["FF 03 09 01 01", "FF 03 FE 01 09"].map(hexBytes))
        rx(a, "FF 03 09 01 01")
        XCTAssertEqual(a.switches[1].isOn, true)
        let count = t.written.count
        for id in [0x01, 0x03, 0x18, 0x10, 0x22] { a.setSwitch(id, true) }
        XCTAssertEqual(t.written.count, count, "reset, rename, sleep mode and EQ are never sent")
    }

    func testQCYSilenceClosesTheLEConnection() {
        let (a, t) = openQCY()
        for _ in 0..<QCYAdapter.maxMissedReplies { a.selectNoise(0x020000); clock.advance(QCYAdapter.responseTimeout) }
        XCTAssertTrue(a.gaveUp)
        XCTAssertFalse(a.channelOpen)
        XCTAssertEqual(t.closes, 1)
        a.disconnect()
        XCTAssertEqual(t.closes, 1)
    }

    func testLELinkRules() {
        let profile = QCYAdapter.leProfile
        XCTAssertTrue(LEControlLink.opens(CBUUID(string: "1002"), required: profile.notify))
        XCTAssertFalse(LEControlLink.opens(CBUUID(string: "0008"), required: profile.notify))
        XCTAssertTrue(LEControlLink.opens(CBUUID(string: "0008"), required: JBLAdapter.leProfile.notify))
        XCTAssertTrue(LEControlLink.companyMatches(Data([0x1C, 0x52, 0x00]), profile.advertisedCompany))
        XCTAssertFalse(LEControlLink.companyMatches(Data([0x52, 0x1C]), profile.advertisedCompany))
        XCTAssertFalse(LEControlLink.companyMatches(nil, profile.advertisedCompany))
        XCTAssertTrue(LEControlLink.companyMatches(nil, nil))
        XCTAssertTrue(LEControlLink.sameName("JBL Live 770NC", "JBL LIVE770NC"))
        XCTAssertFalse(LEControlLink.sameName("QCY MeloBuds Pro+", "QCY MeloBuds Pro"))
        XCTAssertFalse(LEControlLink.sameName(nil, ""))
    }

    // MARK: Routing

    func testOnlyTheTestedModelsMatch() {
        BrandSwitchFixture.withUnsetSwitches {
            @MainActor func type(_ id: DeviceIdentity) -> ObjectIdentifier? { ExperimentalAdapters.adapterType(for: id, enabled: true).map { ObjectIdentifier($0) } }
            for name in ["JBL TUNE770NC", "JBL Tune 770NC", "JBL TUNE670NC"] { XCTAssertEqual(type(identity(name)), ObjectIdentifier(JBLTuneAdapter.self), name) }
            for name in ["JBL LIVE770NC", "JBL Live 770NC"] { XCTAssertEqual(type(identity(name)), ObjectIdentifier(JBLAdapter.self), name) }
            for name in ["realme Buds Air7 Pro", "realme Buds Air 7 Pro"] { XCTAssertEqual(type(identity(name)), ObjectIdentifier(RealmeAdapter.self), name) }
            XCTAssertEqual(type(identity("QCY MeloBuds Pro")), ObjectIdentifier(QCYAdapter.self))
            for name in ["Bose QC35", "Bose QuietComfort 35", "Bose QC 35"] { XCTAssertEqual(type(identity(name)), ObjectIdentifier(BoseQC35Adapter.self), name) }
            XCTAssertEqual(type(identity("Bose", vendor: 0x9E, product: 0x400C)), ObjectIdentifier(BoseQC35Adapter.self))
            for id in [identity("Bose QC35 II"), identity("Bose QuietComfort 35 II"), identity("My QC35", vendor: 0x9E, product: 0x4020), identity("Bose QC45")] {
                XCTAssertNotEqual(type(id), ObjectIdentifier(BoseQC35Adapter.self), id.name)
            }
            for name in ["QCY AilyBuds Pro", "QCY HT10", "QCY MeloBuds Pro+", "QCY MeloBuds N70", "realme Buds Air7", "realme Buds Air 6 Pro",
                         "JBL Tune 760NC", "JBL Live 670NC", "JBL TUNE BUDS"] {
                XCTAssertNil(type(identity(name)), name)
            }
            XCTAssertNil(type(identity("QCY MeloBuds Pro", isAudio: false)))
        }
    }

    func testOwnSwitches() {
        BrandSwitchFixture.assertOwnSwitch(.qcy, device: identity("QCY MeloBuds Pro"), other: identity("CMF Buds Pro 2"))
        BrandSwitchFixture.assertOwnSwitch(.realme, device: identity("realme Buds Air7 Pro"), other: identity("CMF Buds Pro 2"))
    }
}
