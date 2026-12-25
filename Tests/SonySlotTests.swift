// Test vectors: packets received from real headphones, published in mos9527/SonyHeadphonesClient
// (MIT), revision 6d6296ad48e02d58a9d1eb65a6f546a3a8069824, tests/WF-1000XM5-6.1.0,
// tests/WF-LC900-2.0.3-equalizer and tests/WH-1000XM3-4.5.2. Read 2026-12-23. Not recorded on
// this project's own hardware.
import XCTest

@MainActor
final class SonySlotTests: XCTestCase {
    private let multipointName: [UInt8] = [0xd1, 0xd2, 0x00, 0x01, 0x12] + Array("MULTIPOINT_SETTING".utf8)
        + [0x29] + Array("MULTIPOINT_SETTING_SUMMARY_LDAC_AVAILABLE".utf8)

    private func connect(_ name: String, start: [UInt8]) -> SonySession {
        let session = SonySession()
        session.begin(name: name)
        session.acknowledge()
        session.device(start)
        session.drain()
        XCTAssertEqual(session.controller.state, .connected)
        return session
    }

    func testEarbudsWithSidetoneFirstDoNotConfuseItWithMultipoint() {
        let session = connect("WF-1000XM5", start: [0x01, 0x00, 0x03, 0x00, 0x30, 0x18, 0x00, 0x00])
        XCTAssertTrue(session.payloads.contains([0xd0, 0xd1, 0x01]))
        session.device([0xd1, 0xd1, 0x00, 0x01, 0x10] + Array("SIDETONE_SETTING".utf8)
                       + [0x18] + Array("SIDETONE_SETTING_SUMMARY".utf8))
        session.device([0xd7, 0xd1, 0x00, 0x01], sequence: 1)
        session.device(multipointName)
        session.device([0xd7, 0xd2, 0x00, 0x00], sequence: 1)

        let hp = session.controller
        XCTAssertEqual(hp.sidetone, false)
        XCTAssertEqual(hp.multipoint, true)
        XCTAssertNil(hp.touchPanel, "slot D2 is multipoint on this model")
        XCTAssertEqual(session.sent { hp.setMultipoint(false) },
                       [[0xd8, 0xd2, 0x00, 0x01], [0x98, 0x00, 0x06, 0x01]])
        XCTAssertEqual(session.sent { hp.setSidetone(true) }, [[0xd8, 0xd1, 0x00, 0x00]])
        XCTAssertEqual(session.sent { hp.setTouchPanel(false) }, [], "no such slot, nothing written")
    }

    func testRecordedEarbudStateIsRead() {
        let session = connect("WF-1000XM5", start: [0x01, 0x00, 0x03, 0x00, 0x30, 0x18, 0x00, 0x00])
        let replies: [[UInt8]] = [
            [0x05, 0x02, 0x05, 0x36, 0x2e, 0x31, 0x2e, 0x30], [0x13, 0x02, 0x02],
            [0x67, 0x17, 0x01, 0x00, 0x01, 0x00, 0x14], [0xf7, 0x0c, 0x01, 0x01],
            [0x57, 0x00, 0xa0, 0x06, 0x14, 0x0b, 0x0a, 0x0d, 0x09, 0x0c], [0xe7, 0x01, 0x01],
            [0x27, 0x05, 0x10, 0x00], [0xf7, 0x01, 0x00],
            [0x23, 0x09, 0x00, 0x00, 0x64, 0x00, 0x64, 0x64], [0x23, 0x0a, 0x35, 0x00, 0x1e]
        ]
        for (index, reply) in replies.enumerated() { session.device(reply, sequence: UInt8(index % 2)) }
        let hp = session.controller
        XCTAssertEqual(hp.firmware, "6.1.0")
        XCTAssertEqual(hp.codec, .aac)
        XCTAssertEqual(hp.noiseMode, .off)
        XCTAssertEqual(hp.speakToChat, false)
        XCTAssertEqual(hp.clearBass, 10)
        XCTAssertEqual(hp.eqBands, [1, 0, 3, -1, 2])
        XCTAssertEqual(hp.dsee, true)
        XCTAssertEqual(hp.autoPowerOff, .whenTakenOff)
        XCTAssertEqual(hp.pauseWhenTakenOff, true)
        XCTAssertNil(hp.batteryLeft)
        XCTAssertEqual(hp.batteryRight, 100)
        XCTAssertEqual(hp.batteryCase, 53)
    }

    func testClipUsesTheSecondSlotForMultipointAndIgnoresAnUnknownList() {
        let session = connect("LinkBuds Clip", start: [0x01, 0x00, 0x03, 0x00, 0x30, 0x15, 0x00, 0x00])
        session.device(multipointName)
        session.device([0xd7, 0xd2, 0x00, 0x00], sequence: 1)
        session.device([0xd1, 0xd3, 0x01, 0x01, 0x17] + Array("TAP_SENSITIVITY_SETTING".utf8) + [0x00])
        session.device([0xd7, 0xd3, 0x01, 0x00], sequence: 1)
        session.device([0x51, 0x00, 0x0a, 0x0d, 0x08, 0x00, 0x00, 0x30, 0x00, 0x31, 0x00, 0x32, 0x00,
                        0x33, 0x00, 0xa0, 0x00, 0xa1, 0x00, 0xa2, 0x00])
        session.device([0x57, 0x00, 0x33, 0x0a, 0x03, 0x04, 0x05, 0x07, 0x07, 0x07, 0x06, 0x06, 0x04, 0x03], sequence: 1)
        let hp = session.controller
        XCTAssertEqual(hp.multipoint, true)
        XCTAssertNil(hp.touchPanel)
        XCTAssertNil(hp.sidetone)
        XCTAssertNil(hp.noiseMode)
        XCTAssertEqual(hp.eqBands, [-3, -2, -1, 1, 1, 1, 0, 0, -2, -3])
        XCTAssertEqual(hp.eqRange, 6)
    }

    func testLegacyNamesPrecedeTheTypeByte() {
        let session = connect("WH-1000XM3", start: [0x01, 0x00, 0x40, 0x10])
        session.device([0xd1, 0xd1, 0x02, 0x16] + Array("ASSIGNABLE_KEY_SETTING".utf8) + [0x00, 0x02])
        session.device([0xd1, 0xd2, 0x02, 0x13] + Array("TOUCH_PANEL_SETTING".utf8) + [0x00, 0x01], sequence: 1)
        session.device([0xd7, 0xd1, 0x02, 0x00])
        session.device([0xd7, 0xd2, 0x01, 0x01], sequence: 1)
        let hp = session.controller
        XCTAssertEqual(hp.customButton, .ambientControl)
        XCTAssertEqual(hp.touchPanel, true)
        XCTAssertNil(hp.multipoint)
        XCTAssertEqual(session.sent { hp.setTouchPanel(false) }, [[0xd8, 0xd2, 0x01, 0x00]])
        XCTAssertEqual(session.sent { hp.setCustomButton(.google) }, [[0xd8, 0xd1, 0x02, 0x01]])
    }

    func testValueBeforeNameAndBrokenNames() {
        var features = SonyFeatures(namesSlots: true)
        func read(_ bytes: [UInt8]) -> SonyUpdate? {
            features.read(SonyFrame(kind: .primary, sequence: 0, payload: bytes))
        }
        XCTAssertNil(read([0xd7, 0xd2, 0x00, 0x01]), "an unnamed slot is never shown")
        XCTAssertNil(read([0xd1, 0xd2, 0x00, 0x01]))
        XCTAssertNil(read([0xd1, 0xd2, 0x00, 0x01, 0x40, 0x4d]), "length past the end")
        XCTAssertEqual(read(multipointName), .multipoint(false))
        XCTAssertNil(read([0xd9, 0xd2, 0x00]))
        XCTAssertTrue(features.requests(for: .touchPanel(true)).isEmpty)
    }

    func testVerifiedModelIsAskedNothingNewEvenAfterAnotherModel() {
        let session = connect("WF-1000XM5", start: [0x01, 0x00, 0x03, 0x00, 0x30, 0x18, 0x00, 0x00])
        session.connect()
        XCTAssertFalse(session.payloads.contains { $0.first == 0xd0 })
        XCTAssertTrue(session.payloads.contains([0xd6, 0xd1]))
        session.device([0xd7, 0xd1, 0x00, 0x00])
        session.device([0xd7, 0xd2, 0x00, 0x00], sequence: 1)
        XCTAssertEqual(session.controller.multipoint, true)
        XCTAssertEqual(session.controller.touchPanel, true)
    }

    func testTouchPanelSwitchIsHiddenOnlyOnWH1000XM5() {
        let session = SonySession()
        session.connect()
        session.device([0xd7, 0xd2, 0x00, 0x00])
        XCTAssertEqual(session.controller.touchPanel, true, "the headphones still report it")
        XCTAssertNil(session.controller.touchPanelSwitch)

        for model in SonyModel.catalog where model != .wh1000xm5 {
            session.controller.model = model
            XCTAssertEqual(session.controller.touchPanelSwitch, true, model.displayName)
        }
    }

    /// docs/multibrand/support-list.md is generated from adapter-support.json; it listed the touch
    /// panel for the WH-1000XM5 after the switch had been removed there.
    func testSupportListOffersTheTouchPanelOnlyWhereTheAppShowsIt() throws {
        let docs = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("docs/multibrand")
        let json = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: docs.appendingPathComponent("adapter-support.json"))) as? [String: Any])
        let sony = try XCTUnwrap((json["adapters"] as? [String: Any])?["sony"] as? [String: Any])
        let models = try XCTUnwrap(sony["models"] as? [String: [String: Any]])
        let list = try String(contentsOf: docs.appendingPathComponent("support-list.md"), encoding: .utf8)
        var checked = 0
        for (id, entry) in models {
            let model = SonyModel.identify(id.replacingOccurrences(of: "sony-", with: "").replacingOccurrences(of: "-", with: " ")
                .uppercased().replacingOccurrences(of: "WH ", with: "WH-").replacingOccurrences(of: "WF ", with: "WF-"))
            guard !model.keepsTouchPanelSetting else { continue }
            checked += 1
            XCTAssertFalse(try XCTUnwrap(entry["write"] as? [String]).contains("dokunmatik panel"), id)
            let row = try XCTUnwrap(list.split(separator: "\n").first { $0.hasPrefix("| \(model.displayName) |") })
            XCTAssertFalse(row.contains(", dokunmatik panel,"), id)
        }
        XCTAssertEqual(checked, 1)
    }
}
