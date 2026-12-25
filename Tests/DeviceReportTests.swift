import XCTest

/// The hardware self-test and "Report my device" cover every adapter and never carry personal data:
/// no Bluetooth name (it can hold a person's name), no address, no serial.
@MainActor
final class DeviceReportTests: XCTestCase {
    private let personalName = "Ayşe Yılmaz's Pixel Buds Pro"

    private func controller(fastPair: Bool) -> (HeadphoneController, FakeDevice, FastPairAdapter?) {
        let device = FakeDevice()
        device.displayName = personalName
        device.isConnectedNow = true
        let hp = HeadphoneController()
        hp.buildChannel = .testFlight
        let services: Set<String> = fastPair ? [KnownService.audioSink, FastPairAdapter.serviceUUID] : [KnownService.audioSink]
        let identity = DeviceIdentity(name: personalName, address: device.address, vendorID: 0x00E0, productID: 0x1234,
                                      serviceUUIDs: services, isAudio: true)
        let basic: (AdapterHost) -> GenericBluetoothAdapter = {
            GenericBluetoothAdapter(device: device, identity: identity, host: $0, routing: FakeRouting(),
                                    battery: FakeBattery(), schedule: { _, _ in }, now: { Date() })
        }
        var fp: FastPairAdapter?
        if fastPair {
            let a = FastPairAdapter(device: device, identity: identity, host: hp, makeBasic: basic, openChannel: { _, _ in })
            a.link.writeOverride = { _ in true }
            hp.use(a)
            fp = a
        } else {
            hp.use(basic(hp))
        }
        hp.state = .connected
        hp.battery = 80
        return (hp, device, fp)
    }

    private func assertNoPersonalData(_ text: String, _ device: FakeDevice, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertFalse(text.contains("Ayşe"), "Bluetooth name leaked:\n\(text)", file: file, line: line)
        XCTAssertFalse(text.contains("Yılmaz"), file: file, line: line)
        XCTAssertFalse(text.localizedCaseInsensitiveContains(device.address), "address leaked:\n\(text)", file: file, line: line)
        XCTAssertFalse(text.localizedCaseInsensitiveContains(device.address.replacingOccurrences(of: ":", with: "")), file: file, line: line)
        XCTAssertFalse(text.localizedCaseInsensitiveContains(device.address.replacingOccurrences(of: ":", with: "-")), file: file, line: line)
    }

    func testSelfTestRunsForHeadphonesWithoutABrandAdapter() async {
        let (hp, device, _) = controller(fastPair: false)
        let report = await HardwareSelfTest(hp, pause: { _ in }, switches: { [] }, appVersion: "1.5 (13)").run()
        XCTAssertFalse(report.text.contains("Not run"))
        XCTAssertTrue(report.text.contains("Adapter generic"))
        XCTAssertTrue(report.text.contains("Capabilities: connection, playOnMac, autoSwitch, battery"))
        XCTAssertTrue(report.text.contains("Battery: sent [-] expected level, reported 80% → OK"))
        XCTAssertTrue(report.text.contains("PnP vendor 0x00E0 product 0x1234"))
        XCTAssertEqual(report.passed, report.steps.count)
        assertNoPersonalData(report.text, device)
    }

    func testSelfTestListsWhatTheFastPairAdapterRead() async {
        let (hp, device, fp) = controller(fastPair: true)
        fp?.handleLink(.opened)
        // Model ID, firmware "1.0", SASS capability and switching preference replies.
        fp?.handleLink(.data(hexBytes("03010003AABBCC") + hexBytes("03090003312E30")
                             + hexBytes("071100040102AB00") + hexBytes("0722000180")))
        let report = await HardwareSelfTest(hp, pause: { _ in }, switches: { [] }, appVersion: "1.5 (13)").run()
        XCTAssertTrue(report.text.contains("Adapter fastPair · experimental"))
        XCTAssertTrue(report.text.contains("Fast Pair model ID: sent [-] expected answer, reported AABBCC → OK"))
        XCTAssertTrue(report.text.contains("SASS capability (0x11): sent [-] expected answer, reported 01 02 AB 00 → OK"))
        XCTAssertTrue(report.text.contains("SASS switching preference (0x22): sent [-] expected answer, reported 80 → OK"))
        assertNoPersonalData(report.text, device)
    }

    func testDeviceReportCoversEveryAdapterWithoutPersonalData() {
        for fastPair in [false, true] {
            let (hp, device, _) = controller(fastPair: fastPair)
            let text = HardwareSelfTest.deviceReport(hp, appVersion: "1.5 (13)")
            XCTAssertTrue(text.hasPrefix("Headphone Dial device report"))
            XCTAssertTrue(text.contains("Adapter \(fastPair ? "fastPair" : "generic")"))
            XCTAssertTrue(text.contains("Battery readable: yes"))
            assertNoPersonalData(text, device)
        }
    }

    func testDeviceReportForSonyNamesTheCatalogModelOnly() {
        let session = SonySession()
        session.connect()
        let text = HardwareSelfTest.deviceReport(session.controller, appVersion: "1.5 (13)")
        XCTAssertTrue(text.contains("Adapter sony"))
        XCTAssertTrue(text.contains("Model \(session.controller.model.displayName)"))
        XCTAssertFalse(text.localizedCaseInsensitiveContains("AA:BB:CC:DD:EE:99"))
    }

    func testCatalogModelNeverFallsBackToTheBluetoothName() {
        XCTAssertEqual(HardwareSelfTest.catalogModel(nil), "unknown brand")
        let match = BrandCatalog.match(DeviceIdentity(name: personalName, address: "11:22:33:44:55:66",
                                                      vendorID: nil, productID: nil, isAudio: true))
        XCTAssertFalse(HardwareSelfTest.catalogModel(match).contains("Ayşe"))
    }
}
