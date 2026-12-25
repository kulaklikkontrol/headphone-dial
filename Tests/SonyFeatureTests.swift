import XCTest

final class SonyFeatureTests: XCTestCase {
    private let address = "AA:BB:CC:DD:EE:01"
    private let otherAddress = "AA:BB:CC:DD:EE:02"

    private func read(_ bytes: [UInt8], kind: SonyFrame.Kind = .primary,
                      using features: inout SonyFeatures) -> SonyUpdate? {
        features.read(SonyFrame(kind: kind, sequence: 0, payload: bytes))
    }

    private func legacyFeatures() -> SonyFeatures {
        var features = SonyFeatures()
        _ = read([0x01, 0x00, 0x00, 0x00], using: &features)
        return features
    }

    func testInitializationUsesOnlyTheFirstPrimaryReplyAndDistinguishesGenerations() {
        var features = SonyFeatures()
        let reply: [UInt8] = [0x01, 0x00, 0x03, 0x00, 0x20, 0x16, 0x00, 0x00]
        XCTAssertNil(read(reply, kind: .secondary, using: &features))
        XCTAssertEqual(read(reply, using: &features), .initialized)
        XCTAssertEqual(features.version, .v2)
        XCTAssertEqual(features.peripheralType, 0x02)
        XCTAssertNil(read([0x01, 0x00, 0x00, 0x00], using: &features))
        XCTAssertEqual(features.version, .v2)
        let legacy = legacyFeatures()
        XCTAssertEqual(legacy.version, .v1)
        XCTAssertEqual(legacy.peripheralType, 0x00)
        for count in [1, 2, 3, 5, 7] {
            var features = SonyFeatures()
            XCTAssertEqual(read([0x01] + Array(repeating: 0, count: count - 1), using: &features), .initialized)
            XCTAssertEqual(features.version, .v2)
        }
    }

    func testModelCatalogMapsNamesFormsAndBatteryRatings() {
        let cases: [(String, String, SonyModel.Form, Double)] = [
            ("WH-1000XM4", "WH-1000XM4", .overEar, 30),
            ("LE_wh-1000xm5", "WH-1000XM5", .overEar, 30),
            ("WH-1000XM6", "WH-1000XM6", .overEar, 30),
            ("WF-1000XM4", "WF-1000XM4", .inEar, 8),
            ("WF-1000XM5", "WF-1000XM5", .inEar, 8),
            ("WF-1000XM6", "WF-1000XM6", .inEar, 8),
            ("LinkBuds S", "LinkBuds S", .inEar, 6),
            ("LinkBuds Fit", "LinkBuds Fit", .inEar, 6),
            ("LinkBuds Open", "LinkBuds Open", .inEar, 6),
            ("WH-CH720N", "WH-CH720N", .overEar, 35),
            ("wh-ch720", "WH-CH720N", .overEar, 35),
            ("ULT WEAR", "ULT WEAR", .overEar, 30),
            ("WH-ULT900N", "ULT WEAR", .overEar, 30),
            ("WH-1000XM3", "WH-1000XM3", .overEar, 20),
            ("WF-1000XM3", "WF-1000XM3", .inEar, 6),
            ("LinkBuds Clip", "LinkBuds Clip", .inEar, 6),
            ("WF-LC900", "LinkBuds Clip", .inEar, 6),
            ("WF-LS910N", "LinkBuds Fit", .inEar, 6),
            ("WH-XB910N", "WH-XB910N", .overEar, 20),
            ("WF-C700N", "WF-C700N", .inEar, 6),
            ("WF-C710N", "WF-C710N", .inEar, 6),
            ("WH-1000XM2", "WH-1000XM2", .overEar, 20),
            ("WF-C510", "WF-C510", .inEar, 6),
            ("WF-SP800N", "Sony", .inEar, 6),
            ("Sony headset", "Sony", .overEar, 20),
            ("", "Sony", .overEar, 20)
        ]
        for (advertisedName, displayName, form, hours) in cases {
            let model = SonyModel.identify(advertisedName)
            XCTAssertEqual(model.displayName, displayName, advertisedName)
            XCTAssertEqual(model.form, form, advertisedName)
            XCTAssertEqual(model.batteryHoursWithANC, hours, advertisedName)
            XCTAssertEqual(model.verifiedOnHardware, displayName == "WH-1000XM5", advertisedName)
        }
    }

    func testCatalogHoldsTheNineteenDocumentedModelsWithOnlyXM5Verified() {
        let names = SonyModel.catalog.map(\.displayName)
        XCTAssertEqual(names.count, 19)
        XCTAssertEqual(Set(names).count, 19)
        for model in SonyModel.catalog {
            XCTAssertEqual(SonyModel.identify(model.displayName), model, model.displayName)
            XCTAssertEqual(model.verifiedOnHardware, model.displayName == "WH-1000XM5", model.displayName)
        }
        XCTAssertEqual(SonyModel.identify("WH-1000XM4").generation, .v1)
        XCTAssertEqual(SonyModel.identify("WF-C700N").generation, .v2)
        XCTAssertNil(SonyModel.identify("WH-XB910N").generation)
    }

    @MainActor
    func testUnverifiedSonyModelsStartWithTheMacLayerOnly() {
        let hp = HeadphoneController()
        for model in SonyModel.catalog {
            let adapter = SonyHeadsetAdapter(device: nil, identity: DeviceIdentity(name: model.displayName, address: "", isAudio: true), controller: hp)
            XCTAssertEqual(SonyHeadsetAdapter.matchScore(adapter.identity), 90, model.displayName)
            XCTAssertEqual(adapter.capabilities, model.verifiedOnHardware ? .full : .basic, model.displayName)
        }
    }

    func testV2InitialReadsFollowCaptureOrder() {
        let features = SonyFeatures()
        let reads = features.initialReads(earbuds: false)
        XCTAssertEqual(reads.map(\.payload), [
            [0x04, 0x02], [0x22, 0x00], [0x12, 0x02], [0x66, 0x17], [0x66, 0x19], [0x50, 0x00, 0x00],
            [0x50, 0x04, 0x00], [0x56, 0x00], [0xf6, 0x0c], [0xfa, 0x0c], [0xe6, 0x01], [0xe6, 0x02],
            [0xd6, 0xd2], [0xfa, 0x03], [0xf6, 0x0d], [0xf6, 0x04], [0xf6, 0x01], [0x26, 0x05],
            [0xd6, 0xd1], [0x46, 0x01], [0x30, 0x02], [0x32, 0x02], [0x36, 0x02], [0x36, 0x01]
        ])
        XCTAssertEqual(reads.map(\.kind), Array(repeating: .primary, count: 19) + Array(repeating: .secondary, count: 5))
        XCTAssertEqual(features.initialReads(earbuds: true).map(\.payload),
                       [[0x04, 0x02], [0x22, 0x09], [0x22, 0x0a]] + reads.dropFirst(2).map(\.payload))
        XCTAssertEqual(features.batteryReads(earbuds: true).map(\.key), ["pil-0", "pil-1"])
    }

    func testV1InitialReadsFollowSpecifiedOrder() {
        let features = legacyFeatures()
        let reads = features.initialReads(earbuds: false)
        XCTAssertEqual(reads.map(\.payload), [
            [0x04, 0x02], [0x10, 0x00], [0x18, 0x00], [0x66, 0x02], [0x56, 0x01], [0xf6, 0x05],
            [0xfa, 0x05], [0xe6, 0x02], [0xe6, 0x01], [0xd6, 0xd2], [0xd6, 0xd1], [0xf6, 0x03],
            [0xf6, 0x04], [0x46, 0x01, 0x01], [0x30, 0x00], [0x32, 0x00], [0x36, 0x00]
        ])
        XCTAssertEqual(reads.map(\.kind), Array(repeating: .primary, count: 13) + Array(repeating: .secondary, count: 4))
        XCTAssertEqual(features.initialReads(earbuds: true).map(\.payload),
                       [[0x04, 0x02], [0x10, 0x01], [0x10, 0x02]] + reads.dropFirst(2).map(\.payload))
        XCTAssertEqual(features.batteryReads(earbuds: false), [SonyRequest([0x10, 0x00], key: "pil-0", isRead: true)])
    }

    func testV2BatteryLayoutsAndAbsentEarbuds() {
        var features = SonyFeatures()
        XCTAssertEqual(read([0x23, 0x00, 0x64, 0x00], using: &features), .battery(100, false))
        XCTAssertEqual(read([0x25, 0x00, 0x32, 0x01], using: &features), .battery(50, true))
        XCTAssertEqual(read([0x23, 0x09, 0x20, 0x01, 0x30, 0x00], using: &features), .earbuds(32, 48, true))
        XCTAssertEqual(read([0x25, 0x09, 0x00, 0x01, 0x30, 0x00], using: &features), .earbuds(nil, 48, false))
        XCTAssertEqual(read([0x23, 0x09, 0x00, 0x01, 0x00, 0x01], using: &features), .earbuds(nil, nil, false))
        XCTAssertEqual(read([0x25, 0x0a, 0x13, 0x01], using: &features), .caseBattery(19))
        XCTAssertNil(read([0x23, 0x09, 0x64, 0x00, 0x43], using: &features))
        XCTAssertNil(read([0x25, 0x00, 0x65, 0x01], using: &features))
    }

    func testV1BatteryLayoutsAndAbsentEarbuds() {
        var features = legacyFeatures()
        XCTAssertEqual(read([0x11, 0x00, 0x64, 0x01], using: &features), .battery(100, true))
        XCTAssertEqual(read([0x13, 0x01, 0x26, 0x00, 0x00, 0x01], using: &features), .earbuds(38, nil, false))
        XCTAssertEqual(read([0x11, 0x02, 0x45, 0x00], using: &features), .caseBattery(69))
        XCTAssertNil(read([0x13, 0x09, 0x64, 0x00, 0x43, 0x00], using: &features))
    }

    func testFirmwareUsesAsciiAfterLengthByte() {
        var features = SonyFeatures()
        let message: [UInt8] = [0x05, 0x02, 0x05, 0x32, 0x2e, 0x35, 0x2e, 0x31]
        XCTAssertEqual(read(message, using: &features), .firmware("2.5.1"))
        XCTAssertNil(read([0x05, 0x02, 0x05], using: &features))
        XCTAssertNil(read([0x05, 0x02, 0x01, 0xff], using: &features))
        XCTAssertNil(read(message, kind: .secondary, using: &features))
        var legacy = legacyFeatures()
        XCTAssertEqual(read(message, using: &legacy), .firmware("2.5.1"))
    }

    func testCodecOnBothGenerationsIgnoresExcludedNotifications() {
        var features = SonyFeatures()
        let codecs: [(UInt8, PlaybackCodec)] = [
            (0x01, .sbc), (0x02, .aac), (0x10, .ldac), (0x20, .aptx),
            (0x21, .aptxHD), (0x30, .lc3), (0xff, .unknown)
        ]
        for (byte, codec) in codecs {
            XCTAssertEqual(read([0x13, 0x02, byte], using: &features), .codec(codec))
            XCTAssertEqual(read([0x15, 0x02, byte], using: &features), .codec(codec))
        }
        XCTAssertNil(read([0x15, 0x03, 0x02, 0x01], using: &features))
        XCTAssertNil(read([0x15, 0x02, 0x02, 0x01], using: &features))
        XCTAssertNil(read([0xa5, 0x01, 0x00, 0x01, 0x00], using: &features))
        XCTAssertNil(read([0xf5, 0x0c, 0x00, 0x00], using: &features))
        var legacy = legacyFeatures()
        XCTAssertEqual(read([0x19, 0x00, 0x01], using: &legacy), .codec(.sbc))
        XCTAssertEqual(read([0x1b, 0x00, 0x10], using: &legacy), .codec(.ldac))
    }

    func testV2AmbientWritesMatchCapture() {
        var features = SonyFeatures()
        XCTAssertEqual(read([0x67, 0x17, 0x01, 0x01, 0x00, 0x00, 0x14], using: &features),
                       .ambient(.noiseCancelling, 20, false, nil))
        XCTAssertEqual(features.requests(for: .ambient(.ambient, 20, false)),
                       [SonyRequest([0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x14], key: "ortam")])
        XCTAssertEqual(features.requests(for: .ambient(.noiseCancelling, 20, false)),
                       [SonyRequest([0x68, 0x17, 0x01, 0x01, 0x00, 0x00, 0x14], key: "ortam")])
        XCTAssertEqual(read([0x69, 0x17, 0x01, 0x01, 0x01, 0x00, 0x14], using: &features),
                       .ambient(.ambient, 20, false, nil))
    }

    func testV2AmbientPrioritizesHighestValidSubtypeAndClampsLevel() {
        var features = SonyFeatures()
        XCTAssertEqual(features.requests(for: .ambient(.off, 0, true)).map(\.payload),
                       [[0x68, 0x17, 0x01, 0x00, 0x00, 0x01, 0x01]])
        let basic: [UInt8] = [0x67, 0x15, 0x01, 0x00, 0x01, 0x01, 0x00]
        XCTAssertEqual(read(basic, using: &features), .ambient(.off, 1, true, nil))
        XCTAssertNil(read([0x69, 0x16, 0x01, 0x01, 0x00, 0x00, 0x14], using: &features))
        XCTAssertEqual(features.requests(for: .ambient(.off, 25, false)).map(\.payload),
                       [[0x68, 0x15, 0x01, 0x00, 0x00, 0x00, 0x14]])
        XCTAssertNil(read([0x69, 0x19, 0x01, 0x01, 0x00, 0x01], using: &features))
        XCTAssertEqual(read([0x69, 0x17, 0x01, 0x01, 0x00, 0x01, 0xff], using: &features),
                       .ambient(.noiseCancelling, 20, true, nil))
        XCTAssertNil(read(basic, using: &features))
    }

    func testAdaptiveAmbientRoundTripsOpaqueByteAndToggle() {
        var features = SonyFeatures()
        XCTAssertTrue(features.requests(for: .autoAmbient(true, .ambient, 14, false)).isEmpty)
        let message: [UInt8] = [0x67, 0x19, 0x01, 0x01, 0x01, 0x00, 0x0e, 0x01, 0x52]
        XCTAssertEqual(read(message, using: &features), .ambient(.ambient, 14, false, true))
        XCTAssertNil(read([0x69, 0x17, 0x01, 0x01, 0x00, 0x00, 0x14], using: &features))
        XCTAssertEqual(features.requests(for: .autoAmbient(false, .ambient, 14, false)),
                       [SonyRequest([0x68, 0x19, 0x01, 0x01, 0x01, 0x00, 0x0e, 0x00, 0x52], key: "ortam")])
        XCTAssertEqual(features.requests(for: .ambient(.off, 20, true)),
                       [SonyRequest([0x68, 0x19, 0x01, 0x00, 0x00, 0x01, 0x14, 0x00, 0x52], key: "ortam")])
        XCTAssertEqual(read(Array(message.prefix(7)), using: &features), .ambient(.ambient, 14, false, false))
    }

    func testV1AmbientUsesAndPreservesNoiseType() {
        var features = legacyFeatures()
        XCTAssertEqual(read([0x67, 0x02, 0x11, 0x02, 0x01, 0x01, 0x01, 0x00], using: &features),
                       .ambient(.noiseCancelling, nil, true, nil))
        XCTAssertEqual(features.requests(for: .ambient(.noiseCancelling, 18, true)),
                       [SonyRequest([0x68, 0x02, 0x11, 0x02, 0x02, 0x01, 0x01, 0x00], key: "ortam")])
        XCTAssertEqual(read([0x69, 0x02, 0x11, 0x03, 0x02, 0x01, 0x00, 0x12], using: &features),
                       .ambient(.ambient, 18, false, nil))
        XCTAssertEqual(features.requests(for: .ambient(.noiseCancelling, 18, false)).map(\.payload),
                       [[0x68, 0x02, 0x11, 0x03, 0x01, 0x01, 0x00, 0x00]])
        XCTAssertEqual(features.requests(for: .ambient(.off, 18, false)).map(\.payload),
                       [[0x68, 0x02, 0x00, 0x03, 0x00, 0x01, 0x00, 0x12]])
    }

    func testEqualizerCapabilitiesHonorVariablePresetNames() {
        var features = SonyFeatures()
        let ids: [UInt8] = [0x00, 0x10, 0x11, 0x12, 0x13, 0x14, 0x15, 0x16, 0x17, 0xa0, 0xa1, 0xa2]
        let captured: [UInt8] = [0x51, 0x00, 0x06, 0x15, 0x0c] + ids.flatMap { [$0, 0x00] }
        XCTAssertEqual(read(captured, using: &features), .equalizerCapabilities(ids, 6, 10))
        XCTAssertEqual(read([0x51, 0x04, 0x0a, 0x0f, 0x02, 0x30, 0x02, 0x41, 0x42, 0xa0, 0x00], using: &features),
                       .equalizerCapabilities([0x00, 0x30, 0xa0], 10, 7))
        XCTAssertEqual(read([0x51, 0x00, 0x06, 0x14, 0x00], using: &features), .equalizerCapabilities([], 6, nil))
        XCTAssertNil(read([0x51, 0x00, 0x06, 0x15, 0x01, 0x10, 0x02, 0x41], using: &features))
    }

    func testV2EqualizerDecodesCapturedReplyAndNotification() {
        var features = SonyFeatures()
        XCTAssertEqual(read([0x57, 0x00, 0x15, 0x06, 0x0a, 0x0a, 0x0a, 0x0c, 0x10, 0x14], using: &features),
                       .equalizer(0x15, 0, [0, 0, 2, 6, 10]))
        XCTAssertEqual(read([0x59, 0x00, 0xa0, 0x06, 0x0b, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a], using: &features),
                       .equalizer(0xa0, 1, [0, 0, 0, 0, 0]))
        XCTAssertEqual(read([0x59, 0x00, 0x80, 0x00], using: &features), .equalizer(0x80, nil, []))
        XCTAssertNil(read([0x57, 0x00, 0x15, 0x06, 0x0a, 0x0a], using: &features))
    }

    func testTenBandEqualizerUsesAdvertisedMidpoint() {
        var features = SonyFeatures()
        _ = read([0x51, 0x04, 0x0a, 0x11, 0x00], using: &features)
        let raw: [UInt8] = [0x07, 0x08, 0x09, 0x08, 0x08, 0x08, 0x08, 0x08, 0x08, 0x08]
        let gains = [-1, 0, 1, 0, 0, 0, 0, 0, 0, 0]
        XCTAssertEqual(read([0x57, 0x00, 0xa2, 0x0a] + raw, using: &features), .equalizer(0xa2, nil, gains))
        XCTAssertEqual(features.requests(for: .customEqualizer(0xa2, gains)).map(\.payload),
                       [[0x58, 0x00, 0xa2, 0x0a] + raw])
    }

    func testTenBandEqualizerUsesSixWhenMidpointIsTen() {
        var features = SonyFeatures()
        _ = read([0x51, 0x04, 0x0a, 0x15, 0x00], using: &features)
        let raw = Array(repeating: UInt8(0x06), count: 10)
        let gains = Array(repeating: 0, count: 10)
        XCTAssertEqual(read([0x59, 0x00, 0xa0, 0x0a] + raw, using: &features), .equalizer(0xa0, nil, gains))
        XCTAssertEqual(features.requests(for: .customEqualizer(nil, gains)).map(\.payload),
                       [[0x58, 0x00, 0xa0, 0x0a] + raw])
    }

    func testV2PresetWriteMatchesCaptureAndQueuesRead() {
        var features = SonyFeatures()
        XCTAssertEqual(features.requests(for: .selectEqualizer(0x15)),
                       [SonyRequest([0x58, 0x00, 0x15, 0x00], key: "eq"),
                        SonyRequest([0x56, 0x00], key: "eq-oku")])
    }

    func testV2CustomEqualizerMatchesCaptureAndClampsValues() {
        var features = SonyFeatures()
        XCTAssertEqual(features.requests(for: .customEqualizer(0x15, [1, 0, 0, 0, 0, 0])),
                       [SonyRequest([0x58, 0x00, 0xa0, 0x06, 0x0b, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a], key: "eq")])
        XCTAssertEqual(features.requests(for: .customEqualizer(0xa1, [0, 0, 0, 0, 0, 0])).map(\.payload),
                       [[0x58, 0x00, 0xa1, 0x06, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a]])
        XCTAssertEqual(features.requests(for: .customEqualizer(0xa2, [Int.min, Int.max, 1, 2, 3, 4])).map(\.payload),
                       [[0x58, 0x00, 0xa2, 0x06, 0x00, 0xff, 0x0b, 0x0c, 0x0d, 0x0e]])
        XCTAssertTrue(features.requests(for: .customEqualizer(nil, Array(repeating: 0, count: 256))).isEmpty)
    }

    func testV1EqualizerUsesLegacySubtypeAndManualIdentifier() {
        var features = legacyFeatures()
        XCTAssertEqual(read([0x59, 0x01, 0xff, 0x06, 0x0b, 0x0a, 0x0a, 0x0a, 0x0a, 0x0a], using: &features),
                       .equalizer(0xff, 1, [0, 0, 0, 0, 0]))
        XCTAssertEqual(features.requests(for: .selectEqualizer(0x17)).map(\.payload),
                       [[0x58, 0x01, 0x17, 0x00], [0x56, 0x01]])
        XCTAssertEqual(features.requests(for: .customEqualizer(0xa2, [0, 1, -1, 0, 0, 0])).map(\.payload),
                       [[0x58, 0x01, 0xff, 0x06, 0x0a, 0x0b, 0x09, 0x0a, 0x0a, 0x0a]])
    }

    func testCurrentSystemNotificationsDecodeTheirSettings() {
        var features = SonyFeatures()
        XCTAssertEqual(read([0xf7, 0x01, 0x00], using: &features), .pauseWhenTakenOff(true))
        XCTAssertEqual(read([0xf9, 0x04, 0x30], using: &features), .voiceAssistant(.mobile))
        XCTAssertEqual(read([0xf7, 0x0c, 0x01], using: &features), .speakToChat(false))
        XCTAssertEqual(read([0xf9, 0x0d, 0x02, 0x01, 0x00], using: &features), .quickAccess(.spotify, .off))
        XCTAssertEqual(read([0xfd, 0x0c, 0x02, 0x03], using: &features), .speakSettings(.low, .off))
    }

    func testCurrentPowerTouchAndSoundNotifications() {
        var features = SonyFeatures()
        for opcode: UInt8 in [0x27, 0x29] {
            XCTAssertEqual(read([opcode, 0x01, 0x00], using: &features), .pauseWhenTakenOff(true))
            XCTAssertEqual(read([opcode, 0x01, 0x01], using: &features), .pauseWhenTakenOff(false))
            XCTAssertNil(read([opcode, 0x01], using: &features))
        }
        XCTAssertEqual(read([0x29, 0x05, 0x10, 0x00], using: &features), .autoPowerOff(.whenTakenOff))
        XCTAssertEqual(read([0x27, 0x05, 0x11, 0x00], using: &features), .autoPowerOff(.off))
        XCTAssertEqual(read([0xd7, 0xd2, 0x00, 0x00], using: &features), .touchPanel(true))
        XCTAssertEqual(read([0xd9, 0xd1, 0x00, 0x01], using: &features), .multipoint(false))
        XCTAssertEqual(read([0xe7, 0x01, 0x01], using: &features), .dsee(true))
        XCTAssertEqual(read([0xe9, 0x02, 0x00], using: &features), .preferSoundQuality(true))
    }

    func testCurrentNoiseButtonCarriesDeviceParameterIntoWrite() {
        var features = SonyFeatures()
        XCTAssertEqual(read([0xfb, 0x03, 0x01, 0x35, 0x01, 0x00, 0x02], using: &features), .ncButton(.cancellingAndAmbient))
        XCTAssertEqual(features.requests(for: .ncButton(.ambientAndOff)).first?.payload,
                       [0xfc, 0x03, 0x01, 0x35, 0x01, 0x00, 0x04])
        XCTAssertEqual(read([0xfd, 0x03, 0x01, 0x2a, 0x01, 0x00, 0x03], using: &features), .ncButton(.cancellingAndOff))
        XCTAssertEqual(features.requests(for: .ncButton(.allModes)).first?.payload,
                       [0xfc, 0x03, 0x01, 0x2a, 0x01, 0x00, 0x01])
    }

    func testCurrentSystemWritesFollowSpecifiedPayloads() {
        var features = SonyFeatures()
        let vectors: [(SonyWrite, [UInt8])] = [
            (.speakToChat(true), [0xf8, 0x0c, 0x00, 0x01]),
            (.speakSettings(nil, nil), [0xfc, 0x0c, 0x00, 0x01]),
            (.speakSettings(.high, .long), [0xfc, 0x0c, 0x01, 0x02]),
            (.quickAccess(.spotify, nil), [0xf8, 0x0d, 0x02, 0x01, 0x00]),
            (.voiceAssistant(.alexa), [0xf8, 0x04, 0x32]),
            (.pauseWhenTakenOff(false), [0xf8, 0x01, 0x01]),
            (.powerOff, [0x24, 0x03, 0x01])
        ]
        for (setting, payload) in vectors {
            XCTAssertEqual(features.requests(for: setting).map(\.payload), [payload])
        }
    }

    func testCurrentPowerTouchAndSoundWritesFollowSpecifiedPayloads() {
        var features = SonyFeatures()
        let vectors: [(SonyWrite, [[UInt8]])] = [
            (.autoPowerOff(.whenTakenOff), [[0x28, 0x05, 0x10, 0x00]]),
            (.touchPanel(false), [[0xd8, 0xd2, 0x00, 0x01]]),
            (.dsee(true), [[0xe8, 0x01, 0x01]]),
            (.preferSoundQuality(true), [[0xe8, 0x02, 0x00]]),
            (.multipoint(true), [[0xd8, 0xd1, 0x00, 0x00], [0x98, 0x00, 0x06, 0x01]])
        ]
        for (setting, payloads) in vectors {
            XCTAssertEqual(features.requests(for: setting).map(\.payload), payloads)
        }
    }

    func testShortOrUnknownCurrentNotificationsDoNotUpdateState() {
        var features = SonyFeatures()
        for payload: [UInt8] in [[0xf7, 0x04], [0xf7, 0x04, 0x77], [0xf9, 0x0d, 0x02, 0x01],
                                 [0xfd, 0x0c, 0x00], [0x27, 0x05, 0x10], [0xd9, 0xd2, 0x00],
                                 [0xe9, 0x02], [0x67, 0x17, 0x01, 0x01, 0x07, 0x00, 0x14]] {
            XCTAssertNil(read(payload, using: &features))
        }
    }

    func testLegacySystemNotificationsAndWritesRetainSpeakFocus() {
        var features = legacyFeatures()
        XCTAssertEqual(read([0xf7, 0x03, 0x00, 0x01], using: &features), .pauseWhenTakenOff(true))
        XCTAssertEqual(read([0xf9, 0x04, 0x01, 0x11, 0x00], using: &features), .autoPowerOff(.off))
        XCTAssertEqual(read([0xf7, 0x05, 0x01, 0x00], using: &features), .speakToChat(false))
        XCTAssertEqual(read([0xfd, 0x05, 0x00, 0x01, 0x01, 0x02], using: &features), .speakSettings(.high, .long))
        XCTAssertEqual(features.requests(for: .speakSettings(.low, .short)).first?.payload,
                       [0xfc, 0x05, 0x00, 0x02, 0x01, 0x00])
        XCTAssertEqual(features.requests(for: .speakToChat(true)).first?.payload, [0xf8, 0x05, 0x01, 0x01])
        XCTAssertEqual(features.requests(for: .pauseWhenTakenOff(false)).first?.payload, [0xf8, 0x03, 0x00, 0x00])
        XCTAssertEqual(features.requests(for: .autoPowerOff(.off)).first?.payload, [0xf8, 0x04, 0x01, 0x11, 0x00])
    }

    func testLegacyTouchAndSoundUseGenerationSpecificCodes() {
        var features = legacyFeatures()
        XCTAssertEqual(read([0xd7, 0xd2, 0x01, 0x01], using: &features), .touchPanel(true))
        XCTAssertEqual(read([0xd9, 0xd1, 0x02, 0x02], using: &features), .customButton(.alexa))
        XCTAssertEqual(read([0xe9, 0x01, 0x00, 0x00], using: &features), .preferSoundQuality(true))
        XCTAssertEqual(read([0xe7, 0x02, 0x00, 0x01], using: &features), .dsee(true))
        XCTAssertEqual(features.requests(for: .touchPanel(true)).first?.payload, [0xd8, 0xd2, 0x01, 0x01])
        XCTAssertEqual(features.requests(for: .customButton(.google)).first?.payload, [0xd8, 0xd1, 0x02, 0x01])
        XCTAssertEqual(features.requests(for: .preferSoundQuality(false)).first?.payload, [0xe8, 0x01, 0x00, 0x01])
        XCTAssertEqual(features.requests(for: .dsee(false)).first?.payload, [0xe8, 0x02, 0x00, 0x00])
        XCTAssertEqual(features.requests(for: .powerOff).first?.payload, [0x22, 0x00, 0x01])
    }

    func testGenerationSpecificUnsupportedWritesAreOmitted() {
        var current = SonyFeatures()
        var legacy = legacyFeatures()
        XCTAssertTrue(current.requests(for: .customButton(.ambientControl)).isEmpty)
        XCTAssertTrue(legacy.requests(for: .multipoint(true)).isEmpty)
        XCTAssertTrue(legacy.requests(for: .quickAccess(.spotify, nil)).isEmpty)
        XCTAssertTrue(legacy.requests(for: .ncButton(.cancellingAndAmbient)).isEmpty)
        XCTAssertTrue(legacy.requests(for: .voiceAssistant(.mobile)).isEmpty)
    }

    func testVoiceGuidanceUsesDifferentEnableBitsAcrossGenerations() {
        var current = SonyFeatures()
        var legacy = legacyFeatures()
        XCTAssertEqual(read([0x47, 0x01, 0x00, 0x01], kind: .secondary, using: &current), .voiceGuidance(true))
        XCTAssertEqual(read([0x49, 0x01, 0x01, 0x01], kind: .secondary, using: &legacy), .voiceGuidance(true))
        XCTAssertEqual(current.requests(for: .voiceGuidance(true)).first,
                       SonyRequest([0x48, 0x01, 0x00], kind: .secondary))
        XCTAssertEqual(legacy.requests(for: .voiceGuidance(true)).first,
                       SonyRequest([0x48, 0x01, 0x01, 0x01], kind: .secondary))
    }

    func testSecondaryCapacityPairingAndAutomaticSourceNotifications() {
        var features = SonyFeatures()
        XCTAssertEqual(read([0x31, 0x02, 0x08, 0x02, 0x01], kind: .secondary, using: &features), .capacity(2))
        XCTAssertEqual(read([0x33, 0x02, 0x01, 0x00], kind: .secondary, using: &features), .pairingMode(true))
        XCTAssertEqual(read([0x35, 0x00, 0x01, 0x01], kind: .secondary, using: &features), .pairingMode(false))
        XCTAssertEqual(read([0x39, 0x01, 0x01], kind: .secondary, using: &features), .autoSourceSwitch(true))
        XCTAssertEqual(features.requests(for: .pairingMode(false)).first?.payload, [0x34, 0x02, 0x00, 0x00])
        XCTAssertEqual(features.requests(for: .autoSourceSwitch(true)).first?.payload, [0x38, 0x01, 0x01])
    }

    func testCurrentDeviceListReadsUTF8ClassAndPlayingSlot() {
        var features = SonyFeatures()
        let name = Array("Rüzgâr".utf8)
        var payload: [UInt8] = [0x37, 0x02, 0x02]
        payload += Array(address.utf8) + [0x02, 0xff, 0xff, 0xff, UInt8(name.count)] + name
        payload += Array(otherAddress.utf8) + [0x00, 0xff, 0xff, 0xff, 0x00, 0x02]
        let devices = [
            PairedDevice(mac: address, name: "Rüzgâr", connected: true, playing: true),
            PairedDevice(mac: otherAddress, name: "", connected: false, playing: false)
        ]
        XCTAssertEqual(read(payload, kind: .secondary, using: &features), .pairedDevices(devices, false))
        payload[0] = 0x39
        XCTAssertEqual(read(payload, kind: .secondary, using: &features), .pairedDevices(devices, true))
    }

    /// A long name cut inside a letter: the list, and with it "Play on Mac", used to be lost.
    func testADeviceNameCutInsideALetterKeepsTheList() throws {
        var features = legacyFeatures()
        let cut = Array("Ayşe".utf8.prefix(3))
        let payload: [UInt8] = [0x37, 0x00, 0x02] + Array(address.utf8) + [0x01, UInt8(cut.count)] + cut
            + Array(otherAddress.utf8) + [0x02, 0x03] + Array("Mac".utf8)
        guard case .pairedDevices(let devices, _)? = read(payload, kind: .secondary, using: &features) else { return XCTFail("no list") }
        XCTAssertEqual(devices.map(\.mac), [address, otherAddress])
        XCTAssertTrue(devices[0].name.hasPrefix("Ay"))
        XCTAssertEqual(devices[1].name, "Mac")
    }

    func testLegacyDeviceListDoesNotRequireClassOrPlayingSlot() {
        var features = legacyFeatures()
        let payload: [UInt8] = [0x37, 0x00, 0x01] + Array(address.utf8) + [0x01, 0x03] + Array("Mac".utf8)
        let device = PairedDevice(mac: address, name: "Mac", connected: true, playing: false)
        XCTAssertEqual(read(payload, kind: .secondary, using: &features), .pairedDevices([device], false))
        XCTAssertEqual(features.requests(for: .refreshDevices).first?.payload, [0x36, 0x00])
    }

    func testTruncatedDeviceListLeavesPeripheralTypeUntouched() {
        var features = SonyFeatures()
        let truncated: [UInt8] = [0x37, 0x00, 0x01] + Array(address.utf8) + [0x01, 0x05, 0x41]
        XCTAssertNil(read(truncated, kind: .secondary, using: &features))
        XCTAssertEqual(features.requests(for: .refreshDevices).first?.payload, [0x36, 0x02])
    }

    func testSourceActionsAndResultValidateAddressAndPreserveCommandKind() {
        var features = SonyFeatures()
        let bytes = Array(address.utf8)
        let vectors: [(SonyWrite, [UInt8])] = [
            (.switchSource(address), [0x3c, 0x01]),
            (.connectSource(address), [0x3c, 0x02, 0x01]),
            (.disconnectSource(address), [0x3c, 0x02, 0x00]),
            (.forgetSource(address), [0x3c, 0x02, 0x02])
        ]
        for (setting, prefix) in vectors {
            XCTAssertEqual(features.requests(for: setting), [SonyRequest(prefix + bytes, kind: .secondary, key: "kaynak")])
        }
        XCTAssertTrue(features.requests(for: .connectSource("not-an-address")).isEmpty)
        XCTAssertEqual(read([0x3d, 0x01, 0x00] + bytes, kind: .secondary, using: &features), .sourceResult(0, address))
        XCTAssertEqual(read([0x3d, 0x01, 0x02] + bytes, kind: .secondary, using: &features), .sourceResult(2, address))
        XCTAssertNil(read([0x3d, 0x01, 0x00] + bytes.dropLast(), kind: .secondary, using: &features))
    }
}
