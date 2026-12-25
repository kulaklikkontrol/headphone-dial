// Test vectors, read 2026-12-23, not recorded on this project's own hardware:
//   CMF Buds Pro 2: packets captured by the author of arslanovngc/nada, rev 415eb84, MIT, copied from
//   docs/protocols/nothing-cmf.md. The event, batched and rejected-CRC frames are built by hand.
//   REDMI Buds 8 Pro: written by hand from the layout in NeiDev-png/redmi_buds_control, rev 87300d9,
//   MIT (docs/protocols/redmi.md); the source publishes no raw capture lines.
import XCTest

@MainActor
final class CapturedAdapterTests: XCTestCase {
    private var host: FakeHost!
    private var clock: ManualScheduler!
    private var written: [[UInt8]] = []

    override func setUp() {
        super.setUp()
        host = FakeHost()
        clock = ManualScheduler()
        written = []
    }

    private func identity(_ name: String, services: Set<String> = [KnownService.audioSink], isAudio: Bool = true) -> DeviceIdentity {
        DeviceIdentity(name: name, address: "11:22:33:44:55:66", vendorID: nil, productID: nil, serviceUUIDs: services, isAudio: isAudio)
    }

    private typealias Make<A> = (BluetoothDeviceHandle, DeviceIdentity, AdapterHost, (AdapterHost) -> GenericBluetoothAdapter,
                                 @escaping (BluetoothDeviceHandle, RFCOMMLink) -> Void) -> A

    private func open<A: VendorSessionAdapter>(_ make: Make<A>, _ name: String) -> A {
        let device = FakeDevice()
        let id = identity(name)
        let a = make(device, id, host, {
            GenericBluetoothAdapter(device: device, identity: id, host: $0, routing: FakeRouting(),
                                    battery: FakeBattery(), schedule: { _, _ in }, now: { Date() })
        }, { _, _ in })
        let clock = self.clock!
        a.schedule = { clock.schedule($0, $1) }
        a.link.writeOverride = { [weak self] (bytes: [UInt8]) -> Bool in
            MainActor.assumeIsolated { self?.written.append(bytes) }
            return true
        }
        a.handleLink(.opened)
        return a
    }

    private func cmfReply(to sent: [UInt8], _ payload: [UInt8]) -> [UInt8] {
        let crc = CMFFrame.crc(payload)
        return [0x55, 0x60, 0x01, sent[3], sent[4] & 0x7F, UInt8(payload.count), 0x00, sent[7]] + payload + [UInt8(crc & 0xFF), UInt8(crc >> 8)]
    }

    // MARK: CMF frames (captured)

    func testCMFFramesMatchTheCapture() {
        func f(_ c: UInt16, _ op: UInt8, _ p: [UInt8] = []) -> [UInt8] { CMFFrame(command: c, operation: op, payload: p).bytes }
        XCTAssertEqual(f(0xC007, 0x0F), hexBytes("55 60 01 07 c0 00 00 0f 2d 1b"))
        XCTAssertEqual(f(0xC01E, 0x10, [0x03]), hexBytes("55 60 01 1e c0 01 00 10 03 90 d9"))
        XCTAssertEqual(f(0xF00F, 0x1C, [0x01, 0x04, 0x00]), hexBytes("55 60 01 0f f0 03 00 1c 01 04 00 fc eb"))
        XCTAssertEqual(f(0xF00F, 0x1D, [0x01, 0x01, 0x00]), hexBytes("55 60 01 0f f0 03 00 1d 01 01 00 fe 47"))
        XCTAssertEqual(f(0xF01D, 0x0A, [0x03, 0x00]), hexBytes("55 60 01 1d f0 02 00 0a 03 00 8a 5b"))
        XCTAssertEqual(f(0xC050, 0x13), hexBytes("55 60 01 50 c0 00 00 13 59 1e"))
    }

    func testCMFParsesCapturedRepliesSplitAndWithGarbage() {
        let battery = hexBytes("55 60 01 07 40 05 00 0f 02 02 64 03 64 1c bc")
        var buf = [0x00, 0x13] + battery + hexBytes("55 60 01 0f 70 00 00 1c ff")
        XCTAssertEqual(CMFFrame.parseMany(&buf), [CMFFrame(command: 0x4007, operation: 0x0F, payload: [2, 2, 100, 3, 100])])
        buf += [0xFF]
        XCTAssertEqual(CMFFrame.parseMany(&buf), [CMFFrame(command: 0x700F, operation: 0x1C)])
        XCTAssertTrue(buf.isEmpty)
        var broken = battery
        broken[10] = 0x63
        XCTAssertEqual(CMFFrame.parseMany(&broken), [], "wrong CRC")
        var batched = hexBytes("55 00 01 22 7c 02 00 01 aa bb") + battery
        XCTAssertEqual(CMFFrame.parseMany(&batched).count, 1, "batched frame dropped, the next one kept")
    }

    // MARK: CMF session

    func testCMFReadsOneAtATimeAndShowsOnlyReportedValues() {
        let a = open(CMFAdapter.init(device:identity:host:makeBasic:openChannel:), "CMF Buds Pro 2")
        XCTAssertEqual(written.count, 1, "one request at a time")
        a.handleLink(.data(cmfReply(to: written[0], [3, 2, 0x80 | 90, 3, 80, 4, 70])))
        XCTAssertEqual(host.batteries.last, BatteryLevels(left: 90, right: 80, caseLevel: 70))
        XCTAssertNil(a.noiseSelection)
        a.handleLink(.data(cmfReply(to: written[1], hexBytes("02 04 00 01 05 00"))))
        XCTAssertEqual(a.noiseSelection, 5, "captured state: off")
        a.handleLink(.data(cmfReply(to: written[2], [3])))
        XCTAssertEqual(a.presetSelection, 3)
        a.handleLink(.data(cmfReply(to: written[3], Array("1.0.1.74".utf8))))
        XCTAssertEqual(written.count, 4)
        XCTAssertTrue(host.logs.contains { $0.contains("1.0.1.74") })

        a.selectNoise(1)
        XCTAssertEqual(written.count, 5)
        XCTAssertEqual(Array(written[4][3...4]), [0x0F, 0xF0])
        XCTAssertEqual(Array(written[4][8...10]), [0x01, 0x01, 0x00])
        XCTAssertEqual(a.noiseSelection, 5, "unchanged until the earbuds report it")
        a.handleLink(.data(cmfReply(to: written[4], [])))
        a.handleLink(.data(cmfReply(to: written[5], hexBytes("02 04 00 01 01 00"))))
        XCTAssertEqual(a.noiseSelection, 1)
    }

    func testCMFSendsOnlyDocumentedCommandsAndValues() {
        let a = open(CMFAdapter.init(device:identity:host:makeBasic:openChannel:), "CMF Buds Pro 2")
        for i in 0..<4 { a.handleLink(.data(cmfReply(to: written[i], []))) }
        for value in -1...300 { a.selectNoise(value); a.selectPreset(value) }
        var i = 4
        while i < written.count { a.handleLink(.data(cmfReply(to: written[i], []))); i += 1 }
        let writes = written.filter { $0[4] == 0xF0 }
        XCTAssertEqual(writes.count, 12, "6 modes and 6 presets")
        XCTAssertEqual(Set(written.map { UInt16($0[3]) | UInt16($0[4]) << 8 }), [0xC007, 0xC01E, 0xC050, 0xC042, 0xF00F, 0xF01D])
    }

    func testCMFEventTimeoutAndEnd() {
        let a = open(CMFAdapter.init(device:identity:host:makeBasic:openChannel:), "CMF Buds Pro 2")
        for i in 0..<4 { a.handleLink(.data(cmfReply(to: written[i], []))) }
        a.handleLink(.data(CMFFrame(command: 0xE003, operation: 0).bytes))
        XCTAssertEqual(written.count, 4, "header CRC is not valid from the earbuds")
        a.handleLink(.data(hexBytes("55 60 01 03 e0 00 00 00 ff ff")))
        XCTAssertEqual(written.count, 5, "mode changed on the earbuds: ask")
        XCTAssertEqual(Array(written[4][3...4]), [0x1E, 0xC0])
        a.handleLink(.data(cmfReply(to: written[4], hexBytes("02 04 00 01 07 00"))))
        XCTAssertEqual(a.noiseSelection, 7)

        for _ in 0..<CMFAdapter.maxMissedReplies { a.selectNoise(1); clock.advance(CMFAdapter.responseTimeout) }
        XCTAssertTrue(a.gaveUp)
        XCTAssertFalse(a.channelOpen)
        XCTAssertNil(a.noiseSelection)
        let count = written.count
        a.selectNoise(2)
        XCTAssertEqual(written.count, count, "closed: nothing written")
    }

    // MARK: REDMI

    func testRedmiFramesAndModes() {
        let a = open(RedmiAdapter.init(device:identity:host:makeBasic:openChannel:), "REDMI Buds 8 Pro")
        XCTAssertTrue(written.isEmpty, "nothing is asked: the source has no read command")
        XCTAssertNil(a.noiseSelection)
        a.handleLink(.data(hexBytes("00 FE DC BA 00 F4 00 06 07 04 00 0B 01")))
        XCTAssertNil(a.noiseSelection, "partial")
        a.handleLink(.data(hexBytes("13 EF")))
        XCTAssertEqual(a.noiseSelection, 1)
        a.handleLink(.data(hexBytes("FE DC BA 00 0E 00 04 08 02 04 00 EF")))
        XCTAssertEqual(a.noiseSelection, 0)

        a.selectNoise(2)
        XCTAssertEqual(written, [hexBytes("FE DC BA C0 F2 00 06 01 04 00 0B 02 01 EF")])
        XCTAssertEqual(a.noiseSelection, 0)
        a.handleLink(.data(hexBytes("FE DC BA 00 F2 00 02 00 01 EF")))
        XCTAssertEqual(a.noiseSelection, 2)
        a.selectNoise(1)
        XCTAssertEqual(written.last, hexBytes("FE DC BA C0 F2 00 06 02 04 00 0B 01 13 EF"))
        a.handleLink(.data(hexBytes("FE DC BA 00 F2 00 02 01 02 EF")))
        XCTAssertEqual(a.noiseSelection, 2, "refused")
        a.selectNoise(9)
        XCTAssertEqual(written.count, 2, "unknown mode is never sent")
    }

    // MARK: Routing

    func testOnlyTheTestedModelsMatch() {
        BrandSwitchFixture.withUnsetSwitches {
            @MainActor func kind(_ n: String) -> AdapterKind { AdapterRegistry.macLayerKind(for: identity(n), experimental: true) }
            XCTAssertEqual(kind("CMF Buds Pro 2"), .cmf)
            XCTAssertEqual(kind("REDMI Buds 8 Pro"), .redmi)
            for other in ["CMF Buds Pro", "CMF Buds 2", "Nothing Ear (2)", "REDMI Buds 8", "Redmi Buds 6 Pro"] {
                XCTAssertEqual(kind(other), .generic, other)
            }
            XCTAssertEqual(CMFAdapter.matchScore(identity("CMF Buds Pro 2", isAudio: false)), 0)
        }
    }

    func testOwnSwitches() {
        BrandSwitchFixture.assertOwnSwitch(.cmf, device: identity("CMF Buds Pro 2"), other: identity("JBL LIVE 770NC"))
        BrandSwitchFixture.assertOwnSwitch(.redmi, device: identity("REDMI Buds 8 Pro"), other: identity("CMF Buds Pro 2"))
    }
}
