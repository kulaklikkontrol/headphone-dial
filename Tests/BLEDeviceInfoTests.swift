import XCTest

/// Bluetooth LE Battery Service (0x180F) and Device Information (0x180A): parsing and the model lookup.
final class BLEDeviceInfoTests: XCTestCase {
    func testBatteryByte() {
        XCTAssertEqual(BLEDeviceInfo.parseBattery(Data([0])), 0)
        XCTAssertEqual(BLEDeviceInfo.parseBattery(Data([73])), 73)
        XCTAssertEqual(BLEDeviceInfo.parseBattery(Data([100, 9])), 100)
        XCTAssertNil(BLEDeviceInfo.parseBattery(Data([101])), "out of the 0–100 range")
        XCTAssertNil(BLEDeviceInfo.parseBattery(Data([0xFF])))
        XCTAssertNil(BLEDeviceInfo.parseBattery(Data()))
        XCTAssertNil(BLEDeviceInfo.parseBattery(nil))
    }

    func testStrings() {
        XCTAssertEqual(BLEDeviceInfo.parseString(Data("WH-1000XM5".utf8)), "WH-1000XM5")
        XCTAssertEqual(BLEDeviceInfo.parseString(Data("Sony\0\0\0".utf8)), "Sony")
        XCTAssertEqual(BLEDeviceInfo.parseString(Data("  Buds 3 \n".utf8)), "Buds 3")
        XCTAssertNil(BLEDeviceInfo.parseString(Data("\0\0".utf8)))
        XCTAssertNil(BLEDeviceInfo.parseString(Data([0xFF, 0xFE])), "not UTF-8")
        XCTAssertNil(BLEDeviceInfo.parseString(nil))
    }

    func testSamePeripheral() {
        XCTAssertTrue(BLEDeviceInfo.sameDevice(peripheralName: "WH-1000XM5", deviceName: "WH-1000XM5"))
        XCTAssertTrue(BLEDeviceInfo.sameDevice(peripheralName: "LE-WH-1000XM5", deviceName: "WH-1000XM5"))
        XCTAssertTrue(BLEDeviceInfo.sameDevice(peripheralName: "Acme Max LE", deviceName: "acme max"))
        XCTAssertFalse(BLEDeviceInfo.sameDevice(peripheralName: "WH-1000XM4", deviceName: "WH-1000XM5"))
        XCTAssertFalse(BLEDeviceInfo.sameDevice(peripheralName: nil, deviceName: "WH-1000XM5"))
        XCTAssertFalse(BLEDeviceInfo.sameDevice(peripheralName: "", deviceName: ""))
    }

    func testModelFromDeviceInfo() {
        let m = BrandCatalog.match(deviceInfo: BLEDeviceInfo(manufacturer: "Sony", model: "WH-1000XM5"))
        XCTAssertEqual(m?.model?.id, "sony-wh-1000xm5")
        XCTAssertEqual(m?.reason, .deviceInfo("wh 1000xm5"))
        XCTAssertEqual(m?.reason.isExact, true)
        XCTAssertNil(BrandCatalog.match(deviceInfo: BLEDeviceInfo(battery: 50)), "battery only")
        XCTAssertNil(BrandCatalog.match(deviceInfo: BLEDeviceInfo(manufacturer: "Sony", model: "Unknown 9")),
                     "the brand alone is not a model")
    }

    @MainActor
    func testRefinesOnlyAnOpenModelOfTheSameBrand() {
        let info = BLEDeviceInfo(manufacturer: "Sony", model: "WH-1000XM5")
        let sony = BrandCatalog.brands.first { $0.id == "sony" }!
        let bose = BrandCatalog.brands.first { $0.id == "bose" }!
        let brandOnly = BrandMatch(brand: sony, model: nil, reason: .brandName("sony"))
        XCTAssertEqual(HeadphoneController.refined(brandOnly, deviceInfo: info)?.model?.id, "sony-wh-1000xm5")
        XCTAssertEqual(HeadphoneController.refined(nil, deviceInfo: info)?.brand.id, "sony")
        XCTAssertNil(HeadphoneController.refined(BrandMatch(brand: bose, model: nil, reason: .vendorID(0x009E)), deviceInfo: info),
                     "another brand: keep what the name said")
        let known = BrandCatalog.match(DeviceIdentity(name: "WH-1000XM4", address: "", isAudio: true))
        XCTAssertNotNil(known?.model)
        XCTAssertNil(HeadphoneController.refined(known, deviceInfo: info), "a known model is never replaced")
    }

    func testUniqueMatchRefusesTwoPairsOfTheSameName() {
        let names = { (n: [String?]) in n }
        XCTAssertEqual(BLEDeviceInfo.uniqueMatch(names(["LE-WH-1000XM5", "Buds 3"]), name: { $0 }, deviceName: "WH-1000XM5"),
                       "LE-WH-1000XM5")
        XCTAssertNil(BLEDeviceInfo.uniqueMatch(names(["WH-1000XM5", "LE-WH-1000XM5"]), name: { $0 }, deviceName: "WH-1000XM5"),
                     "two pairs: no answer rather than the other pair's battery")
        XCTAssertNil(BLEDeviceInfo.uniqueMatch(names(["Buds 3", nil]), name: { $0 }, deviceName: "WH-1000XM5"))
        XCTAssertNil(BLEDeviceInfo.uniqueMatch(names([]), name: { $0 }, deviceName: "WH-1000XM5"))
    }

    func testAUniqueCandidateWithTheSameNameMustStillProveItsAddress() {
        let name = "WH-1000XM5"
        XCTAssertEqual(BLEDeviceInfo.uniqueMatch([name], name: { $0 }, deviceName: name), name)
        let systemID = Data([0x48, 0x34, 0x12, 0xFE, 0xFF, 0x56, 0x34, 0x12])
        XCTAssertFalse(BLEDeviceInfo.verifiesAddress("12:34:56:12:34:47", systemID: systemID))
        XCTAssertFalse(BLEDeviceInfo.verifiesAddress("12:34:56:12:34:48", systemID: nil))
        XCTAssertFalse(BLEDeviceInfo.verifiesAddress("12:34:56:12:34:48", systemID: Data(systemID.reversed())))
        XCTAssertTrue(BLEDeviceInfo.verifiesAddress("12-34-56-12-34-48", systemID: systemID))
    }

    @MainActor
    func testSamePeerWaitsForThePreviousConnectionToTerminate() {
        let queue = BLEReadQueue(timeout: 60)
        var transport = BLETransportSession<String>()
        queue.isReady = { transport.state == .idle }
        queue.begin = { transport.start($0.id, peer: "same peer") }
        queue.end = { _ = transport.cancel($0.id) }
        let a = queue.enqueue(name: "A", address: "a") { _ in }
        let b = queue.enqueue(name: "B", address: "b") { _ in }
        XCTAssertEqual(transport.request(for: "same peer"), a)
        queue.finish(id: a, with: nil)
        XCTAssertNil(queue.active)
        XCTAssertNil(transport.request(for: "same peer"), "old peripheral callbacks have no active request")
        XCTAssertNil(transport.terminated("unrelated peer"))
        queue.resume()
        XCTAssertNil(queue.active)
        XCTAssertNil(transport.terminated("same peer"), "cancellation completes without terminating B")
        queue.resume()
        XCTAssertEqual(queue.active?.id, b)
        XCTAssertEqual(transport.request(for: "same peer"), b)
        XCTAssertEqual(transport.terminated("same peer"), b)
        queue.finish(id: b, with: nil)
        XCTAssertEqual(queue.pendingCount, 0)
    }

    @MainActor
    func testReadQueueRunsOneReadAtATime() {
        let q = BLEReadQueue(timeout: 60)
        var begun: [String] = [], ended: [String] = [], results: [String: String?] = [:]
        q.begin = { begun.append($0.name) }
        q.end = { ended.append($0.name) }
        let a = q.enqueue(name: "A", address: "a") { results["A"] = $0?.model }
        let b = q.enqueue(name: "B", address: "b") { results["B"] = $0?.model }
        XCTAssertNotEqual(a, b, "every request has its own id")
        XCTAssertEqual(begun, ["A"], "B waits for A")
        q.finish(id: a, with: BLEDeviceInfo(manufacturer: nil, model: "Model A"))
        XCTAssertEqual(results["A"], "Model A")
        XCTAssertEqual(ended, ["A"])
        XCTAssertEqual(begun, ["A", "B"])
        q.finish(id: a, with: BLEDeviceInfo(manufacturer: nil, model: "late"))
        XCTAssertEqual(results["A"], "Model A", "a late callback does nothing")
        XCTAssertEqual(q.active?.id, b)
        q.finish(id: b, with: nil)
        XCTAssertEqual(results.count, 2)
        XCTAssertNil(q.active)
        XCTAssertEqual(q.pendingCount, 0)
    }

    @MainActor
    func testReadQueueWaitsForBluetoothAndFailsAll() {
        let q = BLEReadQueue(timeout: 60)
        var ready = false, begun = 0, nils = 0
        q.isReady = { ready }
        q.begin = { _ in begun += 1 }
        q.enqueue(name: "A", address: "a") { if $0 == nil { nils += 1 } }
        q.enqueue(name: "B", address: "b") { if $0 == nil { nils += 1 } }
        XCTAssertEqual(begun, 0, "Bluetooth not ready")
        ready = true
        q.resume()
        XCTAssertEqual(begun, 1)
        q.failAll()
        XCTAssertEqual(nils, 2, "the active and the waiting request complete once each")
        XCTAssertEqual(begun, 1, "nothing starts after failAll")
        XCTAssertEqual(q.pendingCount, 0)
    }

    @MainActor
    func testReadQueueTimesOutWithThePartialResult() {
        let q = BLEReadQueue(timeout: 0.05)
        q.partial = { BLEDeviceInfo(manufacturer: "Acme", model: nil) }
        let done = expectation(description: "timed out")
        q.enqueue(name: "A", address: "a") { info in
            XCTAssertEqual(info?.manufacturer, "Acme")
            done.fulfill()
        }
        wait(for: [done], timeout: 2)
        XCTAssertNil(q.active)
    }

    func testDeviceInfoExplanation() {
        XCTAssertFalse(BrandMatch.Reason.deviceInfo("x").explanation.isEmpty)
    }
}
