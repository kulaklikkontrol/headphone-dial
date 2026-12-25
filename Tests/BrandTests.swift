import IOBluetooth
import XCTest
import SwiftUI

private func identity(_ name: String, vid: UInt16? = nil, pid: UInt16? = nil) -> DeviceIdentity {
    DeviceIdentity(name: name, address: "AA:BB:CC:DD:EE:01", vendorID: vid, productID: pid, isAudio: true)
}

/// A two-brand catalog for the matching order (the real one has no Fast Pair model IDs yet).
private let fixtureBrands: [BrandProfile] = {
    let json = #"""
    [{"id":"acme","displayName":"Acme","accentHex":"#123456","bluetoothCompanyIDs":["0x0A01"],"usbVendorIDs":[],
      "nameMarkers":["acme"],"terms":{},"sources":[],"familyPatterns":{"acme buds":["acme-buds-1","acme-buds-2"]},
      "models":[
        {"id":"acme-buds-1","name":"Buds 1","btNamePatterns":[],"form":"inEar","modes":["anc"],"sources":[],"caseHours":20},
        {"id":"acme-buds-2","name":"Buds 2","btNamePatterns":[],"form":"inEar","modes":["anc"],"sources":[],"caseHours":24,
         "fastPairModelIDs":["ABC123"]},
        {"id":"acme-max","name":"Max","btNamePatterns":["acme max"],"form":"overEar","modes":[],"sources":[],"productIDs":["0x0042"]},
        {"id":"acme-max-pro","name":"Max Pro","btNamePatterns":["acme max pro"],"form":"overEar","modes":["anc"],"sources":[]}]},
     {"id":"other","displayName":"Other","accentHex":"#FFEE00","bluetoothCompanyIDs":["0x0B02","0x0A01"],"usbVendorIDs":[],
      "nameMarkers":["oth"],"terms":{},"sources":[],"models":[]}]
    """#
    return try! JSONDecoder().decode([BrandProfile].self, from: Data(json.utf8))
}()

final class BrandCatalogTests: XCTestCase {
    func testCatalogLoadsAllBrands() {
        let brands = BrandCatalog.brands
        XCTAssertGreaterThanOrEqual(brands.count, 20)
        XCTAssertEqual(Set(brands.map(\.id)).count, brands.count, "brand ids are unique")
        let modelIDs = brands.flatMap { $0.models.map(\.id) }
        XCTAssertEqual(Set(modelIDs).count, modelIDs.count, "model ids are unique")
        for b in brands {
            XCTAssertFalse(b.models.isEmpty, b.id)
            XCTAssertNotNil(BrandAccent.parse(b.accentHex), b.id)
            // No clear Bluetooth SIG entry was found for these; they are recognised by name only.
            let nameOnly: Set = ["1more", "final", "focal", "grado", "haylou", "hyperx", "moondrop", "motorola", "noise",
                                 "philips", "qcy", "soundpeats", "tozo"]
            XCTAssertEqual(b.bluetoothCompanyIDs.isEmpty, nameOnly.contains(b.id), "\(b.id) has a Bluetooth company ID")
            XCTAssertFalse(b.nameMarkers.isEmpty && b.bluetoothCompanyIDs.isEmpty, "\(b.id) can be recognised")
            for (p, ids) in b.familyPatterns ?? [:] {
                XCTAssertEqual(ids.compactMap(b.model(id:)).count, ids.count, "\(b.id) family \(p)")
            }
            for m in b.models {
                for p in m.btNamePatterns { XCTAssertEqual(BrandCatalog.normalize(p), p, "\(m.id) pattern normalised") }
            }
        }
    }

    func testNormalize() {
        XCTAssertEqual(BrandCatalog.normalize("WH-1000XM5"), "wh 1000xm5")
        XCTAssertEqual(BrandCatalog.normalize("  Beoplay  H95 "), "beoplay h95")
        XCTAssertEqual(BrandCatalog.normalize("Écouteurs Ñ"), "ecouteurs n")
        XCTAssertEqual(BrandCatalog.parseHex("0x0DF0"), 0x0DF0)
        XCTAssertEqual(BrandCatalog.parseHex("004c"), 0x004C)
    }

    func testSonyXM5ByName() {
        let m = BrandCatalog.match(identity("WH-1000XM5"))
        XCTAssertEqual(m?.brand.id, "sony")
        XCTAssertEqual(m?.model?.id, "sony-wh-1000xm5")
        XCTAssertEqual(m?.reason, .modelName("wh 1000xm5"))
        XCTAssertEqual(m?.behavior.support, .full(testedOn: "WH-1000XM5"))
    }

    func testProductIDBeatsAMisleadingName() {
        // A WH-1000XM5 renamed "WH-1000XM4" still reports Sony product ID 0x0DF0.
        let m = BrandCatalog.match(identity("WH-1000XM4", vid: 0x054C, pid: 0x0DF0))
        XCTAssertEqual(m?.model?.id, "sony-wh-1000xm5")
        XCTAssertEqual(m?.reason, .productID(0x0DF0))
    }

    func testSonyXM5ByProductIDWhenRenamed() {
        let m = BrandCatalog.match(identity("Kulaklığım", vid: 0x012D, pid: 0x0DF0))
        XCTAssertEqual(m?.model?.id, "sony-wh-1000xm5")
        XCTAssertEqual(m?.reason, .productID(0x0DF0))
    }

    func testVendorServiceConstrainsNameAndSharedFastPairUUIDDoesNotNameBrand() {
        var renamed = identity("Galaxy Buds3")
        renamed.serviceUUIDs = SonyControlService.identifiers
        let match = BrandCatalog.match(renamed)
        XCTAssertEqual(match?.brand.id, "sony")
        XCTAssertEqual(match?.reason, .serviceUUID)
        XCTAssertNil(match?.model)

        var shared = identity("Headset")
        shared.serviceUUIDs = ["0000FE2C-0000-1000-8000-00805F9B34FB"]
        XCTAssertNil(BrandCatalog.match(shared))
    }

    func testNeighbouringModelsDoNotMix() {
        XCTAssertEqual(BrandCatalog.match(identity("WH-1000XM4"))?.model?.id, "sony-wh-1000xm4")
        XCTAssertEqual(BrandCatalog.match(identity("Galaxy Buds3 Pro"))?.model?.id, "samsung-galaxy-buds3-pro")
        XCTAssertEqual(BrandCatalog.match(identity("Galaxy Buds3"))?.model?.id, "samsung-galaxy-buds3")
        XCTAssertEqual(BrandCatalog.match(identity("Pixel Buds Pro 2"))?.model?.id, "google-pixel-buds-pro-2")
        XCTAssertEqual(BrandCatalog.match(identity("Pixel Buds Pro"))?.model?.id, "google-pixel-buds-pro")
    }

    func testJBLModel() {
        let m = BrandCatalog.match(identity("JBL Tour Pro 3"))
        XCTAssertEqual(m?.brand.id, "jbl")
        XCTAssertEqual(m?.model?.id, "jbl-tour-pro-3")
        XCTAssertEqual(m?.isTrueWireless(fallback: false), true)
        XCTAssertEqual(m?.title, "JBL · \(m?.model?.name ?? "")")
    }

    func testUnknownModesNeverReadAsNoNoiseCancelling() throws {
        let brand = try XCTUnwrap(BrandCatalog.brand(id: "bose"))
        let unknown = try XCTUnwrap(brand.model(id: "bose-qc35-ii"))
        XCTAssertEqual(unknown.modesUnknown, true)
        let match = BrandMatch(brand: brand, model: unknown, reason: .modelName("qc35 ii"))
        let rows = BrandFeatureMatrix.rows(match: match, adapterKind: .generic, batteryKnown: false)
        XCTAssertFalse(rows.contains { $0.id == "modes" })
    }

    func testAirPodsFamilyGivesCandidates() {
        let m = BrandCatalog.match(identity("Ahmet’s AirPods Pro"))
        XCTAssertEqual(m?.brand.id, "apple")
        XCTAssertNil(m?.model)
        XCTAssertEqual(m?.reason, .familyName("airpods pro"))
        XCTAssertEqual(Set(m?.candidates.map(\.id) ?? []), ["apple-airpods-pro-1", "apple-airpods-pro-2", "apple-airpods-pro-3"])
        XCTAssertEqual(m?.isTrueWireless(fallback: false), true)
    }

    func testBrandMarkerOnly() {
        let m = BrandCatalog.match(identity("JBL Something New"))
        XCTAssertEqual(m?.brand.id, "jbl")
        XCTAssertNil(m?.model)
        XCTAssertEqual(m?.reason, .brandName("jbl"))
        XCTAssertEqual(m?.isTrueWireless(fallback: true), true, "unknown model keeps the name's guess")
    }

    func testVendorIDOnlyPrefersFirstOwner() {
        let m = BrandCatalog.match(identity("Headset", vid: 0x004C))
        XCTAssertEqual(m?.brand.id, "apple", "0x004C is Apple's; Beats lists it second")
        XCTAssertEqual(m?.reason, .vendorID(0x004C))
    }

    func testUnknownDevice() {
        XCTAssertNil(BrandCatalog.match(identity("Magic Keyboard")))
        XCTAssertNil(BrandCatalog.match(identity("Headset", vid: 0xFFFE)))
    }

    func testShortMarkerNeedsWholeWord() {
        XCTAssertNil(BrandCatalog.match(identity("Bathroom Speaker")), "\"ath\" must not match inside a word")
        XCTAssertEqual(BrandCatalog.match(identity("ATH-M50xBT2"))?.model?.id, "audio-technica-ath-m50xbt2")
    }

    // MARK: Order (fixture catalog)

    func testLongestModelPatternWins() {
        let m = BrandCatalog.match(identity("Acme Max Pro"), in: fixtureBrands)
        XCTAssertEqual(m?.model?.id, "acme-max-pro")
    }

    func testProductIDBeatsFamilyAndMarker() {
        let m = BrandCatalog.match(identity("Acme Buds", vid: 0x0A01, pid: 0x0042), in: fixtureBrands)
        XCTAssertEqual(m?.model?.id, "acme-max")
        XCTAssertEqual(m?.reason, .productID(0x42))
    }

    func testProductIDNeedsTheBrandsVendor() {
        let m = BrandCatalog.match(identity("Acme Buds", vid: 0x0B03, pid: 0x0042), in: fixtureBrands)
        XCTAssertEqual(m?.reason, .familyName("acme buds"))
    }

    func testFastPairModelBeatsFamily() {
        let m = BrandCatalog.match(identity("Acme Buds"), fastPairModelID: "abc123", in: fixtureBrands)
        XCTAssertEqual(m?.model?.id, "acme-buds-2")
        XCTAssertEqual(m?.reason, .fastPairModel("ABC123"))
    }

    func testFamilyBeatsMarker() {
        let m = BrandCatalog.match(identity("Acme Buds"), in: fixtureBrands)
        XCTAssertEqual(m?.reason, .familyName("acme buds"))
        XCTAssertEqual(m?.candidates.map(\.id), ["acme-buds-1", "acme-buds-2"])
    }

    func testSharedVendorIDGoesToTheBrandListingItFirst() {
        XCTAssertEqual(BrandCatalog.match(identity("x", vid: 0x0A01), in: fixtureBrands)?.brand.id, "acme")
        XCTAssertEqual(BrandCatalog.match(identity("x", vid: 0x0B02), in: fixtureBrands)?.brand.id, "other")
    }
}

final class BrandBehaviorTests: XCTestCase {
    func testAppleAndBeatsLeaveSwitchingToMacOS() {
        for id in ["apple", "beats"] {
            let b = BrandBehavior.of(id)
            XCTAssertEqual(b.autoPullDefault, false, id)
            XCTAssertTrue(b.macOSManagesSwitching, id)
            XCTAssertEqual(b.support, .planned, id)
        }
    }

    func testProprietaryBrandsArePlannedNotFaked() {
        for id in ["soundcore", "jabra", "apple", "beats"] {
            XCTAssertEqual(BrandBehavior.of(id).support, .planned, id)
            XCTAssertEqual(SupportBadge.of(BrandBehavior.of(id)), .planned, id)
        }
    }

    func testBrandsWithAnExperimentalAdapterAreExperimental() {
        let kinds: [String: AdapterKind] = ["bose": .bose, "huawei": .huawei,
                                            "technics": .technics, "jbl": .jbl, "samsung": .samsung, "xiaomi": .redmi,
                                            "qcy": .qcy, "realme": .realme]
        for (id, kind) in kinds {
            XCTAssertEqual(BrandBehavior.of(id).support, .experimental(kind), id)
            XCTAssertEqual(SupportBadge.of(BrandBehavior.of(id)), .experimental, id)
        }
    }

    /// Nothing / CMF: only CMF Buds Pro 2 has a usable source; every other model stays planned.
    func testNothingIsPlannedExceptCMFBudsPro2() {
        XCTAssertEqual(BrandBehavior.of("nothing").support, .planned)
        XCTAssertEqual(BrandBehavior.experimentalModels["nothing"], ["cmf-buds-pro-2"])
        XCTAssertEqual(BrandBehavior.of("nothing", modelID: "cmf-buds-pro-2").support, .experimental(.cmf))
        XCTAssertFalse(AdapterKind.all.map(\.rawValue).contains("nothing"))
        XCTAssertNil(AdapterKind(rawValue: "nothing"), "an old saved kind falls back instead of crashing")
        let brand = BrandCatalog.brand(id: "nothing")!
        for model in brand.models where model.id != "cmf-buds-pro-2" {
            XCTAssertEqual(BrandBehavior.of("nothing", modelID: model.id).support, .planned, model.id)
            XCTAssertEqual(SupportBadge.of(brand: brand, model: model), .planned, model.id)
        }
    }

    func testExperimentalBadgeOnlyOnModelsTheAdapterTalksTo() {
        let expected: [String: SupportBadge] = [
            "bose-qc45": .experimental, "nothing-ear-2": .planned, "cmf-buds-pro-2": .experimental, "redmi-buds-8": .macOS,
            "jbl-live-770nc": .experimental, "jbl-tour-pro-3": .macOS,
            "huawei-freebuds-pro-4": .macOS, "samsung-galaxy-buds3-pro": .planned,
        ]
        for brand in BrandCatalog.brands {
            for model in brand.models {
                if let badge = expected[model.id] { XCTAssertEqual(SupportBadge.of(brand: brand, model: model), badge, model.id) }
                if let scope = BrandBehavior.experimentalModels[brand.id], scope.contains(model.id) {
                    XCTAssertEqual(SupportBadge.of(brand: brand, model: model), .experimental, model.id)
                }
            }
        }
        // Every model in a scope exists in the catalog.
        for (brandID, scope) in BrandBehavior.experimentalModels {
            let ids = Set(BrandCatalog.brand(id: brandID)?.models.map(\.id) ?? [])
            XCTAssertTrue(scope.isSubset(of: ids), "\(brandID): \(scope.subtracting(ids))")
        }
    }

    func testEveryBrandAdapterRefreshesTheBrandScreenOnALogLine() {
        for kind: AdapterKind in [.fastPair, .sennheiser, .bose, .huawei, .technics, .jbl, .samsung, .cmf, .redmi, .qcy, .realme] {
            XCTAssertTrue(kind.isBrandAdapter, kind.rawValue)
        }
        XCTAssertFalse(AdapterKind.sony.isBrandAdapter, "XM5 session unchanged")
        XCTAssertFalse(AdapterKind.generic.isBrandAdapter)
    }

    func testBadges() {
        XCTAssertEqual(SupportBadge.of(.of("sony")), .adapter, "the brand row never says tested")
        XCTAssertEqual(SupportBadge.of(.of("sennheiser")), .experimental)
        XCTAssertEqual(SupportBadge.of(.of("google")), .experimental)
        XCTAssertEqual(SupportBadge.of(.of("jbl")), .experimental)
        XCTAssertEqual(SupportBadge.of(.of("marshall")), .macOS)
        XCTAssertNil(BrandBehavior.of("jbl").autoPullDefault)
        XCTAssertEqual(SupportBadge.current(adapterKind: .sony, isHardwareTested: true), .tested)
        XCTAssertEqual(SupportBadge.current(adapterKind: .sony, isHardwareTested: false), .experimental)
        XCTAssertEqual(SupportBadge.current(adapterKind: .fastPair, isHardwareTested: false), .experimental)
        XCTAssertEqual(SupportBadge.current(adapterKind: .generic, isHardwareTested: false), .macOS)
        XCTAssertEqual(SupportBadge.current(adapterKind: .generic, isHardwareTested: false, behavior: .of("soundcore")), .planned)
        XCTAssertEqual(SupportBadge.current(adapterKind: .generic, isHardwareTested: false, behavior: .of("bose")), .macOS,
                       "adapter switched off: the macOS layer only")
        XCTAssertEqual(SupportBadge.current(adapterKind: .bose, isHardwareTested: false, behavior: .of("bose")), .experimental)
        XCTAssertEqual(SupportBadge.current(adapterKind: .generic, isHardwareTested: false, behavior: .of("jbl")), .macOS)
    }

    func testModelBadges() {
        let sony = BrandCatalog.brand(id: "sony")!
        XCTAssertEqual(SupportBadge.of(brand: sony, model: sony.model(id: "sony-wh-1000xm5")!), .tested)
        XCTAssertEqual(SupportBadge.of(brand: sony, model: sony.model(id: "sony-wh-1000xm4")!), .experimental)
        for brand in BrandCatalog.brands {
            for model in brand.models where model.id != "sony-wh-1000xm5" {
                XCTAssertNotEqual(SupportBadge.of(brand: brand, model: model), .tested, model.id)
                XCTAssertNotEqual(SupportBadge.of(brand: brand, model: model), .adapter, model.id)
            }
        }
        let bose = BrandCatalog.brand(id: "bose")!
        XCTAssertEqual(SupportBadge.of(brand: bose, model: bose.models[0]), .experimental)
    }

    func testOnlySomeBeatsSwitchBetweenAppleDevices() {
        XCTAssertTrue(BrandBehavior.of("beats", modelID: "beats-fit-pro").macOSManagesSwitching)
        XCTAssertEqual(BrandBehavior.of("beats", modelID: "beats-fit-pro").autoPullDefault, false)
        XCTAssertTrue(BrandBehavior.of("beats").macOSManagesSwitching, "unknown model: safe side")
        let beats = BrandCatalog.brand(id: "beats")!
        for id in BrandBehavior.beatsAutomaticSwitching {
            XCTAssertNotNil(beats.model(id: id), "\(id) is in the catalog")
        }
        for model in beats.models where !BrandBehavior.beatsAutomaticSwitching.contains(model.id) {
            let b = BrandBehavior.of("beats", modelID: model.id)
            XCTAssertFalse(b.macOSManagesSwitching, model.id)
            XCTAssertEqual(b.autoPullDefault, false, model.id)
            XCTAssertEqual(b.support, .planned, model.id)
        }
        XCTAssertTrue(BrandBehavior.of("apple", modelID: "apple-airpods-pro-2").macOSManagesSwitching)
    }

    func testOnlyXM5IsMarkedHardwareTested() {
        let tested = BrandCatalog.brands.flatMap(\.models).filter { $0.verifiedOnHardware == true }.map(\.id)
        XCTAssertEqual(tested, ["sony-wh-1000xm5"])
    }
}

final class BrandAccentTests: XCTestCase {
    func testParse() {
        XCTAssertEqual(BrandAccent.parse("#FF0000"), .init(r: 1, g: 0, b: 0))
        XCTAssertEqual(BrandAccent.parse("00ff00"), .init(r: 0, g: 1, b: 0))
        XCTAssertNil(BrandAccent.parse("#FFF"))
        XCTAssertNil(BrandAccent.parse(nil))
        XCTAssertNil(BrandAccent.parse("zzzzzz"))
    }

    func testEveryBrandAccentStaysReadable() {
        for b in BrandCatalog.brands {
            let c = BrandAccent.parse(b.accentHex)!
            let light = BrandAccent.adjusted(c, dark: false)
            let dark = BrandAccent.adjusted(c, dark: true)
            XCTAssertLessThanOrEqual(BrandAccent.luminance(light), BrandAccent.maxLuminance + 0.0001, b.id)
            XCTAssertLessThanOrEqual(BrandAccent.luminance(dark), BrandAccent.maxLuminance + 0.0001, b.id)
            XCTAssertGreaterThanOrEqual(BrandAccent.luminance(dark), BrandAccent.minDarkLuminance, "\(b.id) visible in dark mode")
        }
    }

    func testJabraYellowIsDarkened() {
        let yellow = BrandAccent.parse("#FFD100")!
        XCTAssertGreaterThan(BrandAccent.luminance(yellow), BrandAccent.maxLuminance)
        XCTAssertLessThanOrEqual(BrandAccent.luminance(BrandAccent.adjusted(yellow, dark: false)), BrandAccent.maxLuminance)
    }

    func testSonyKeepsItsOwnLook() {
        let sony = BrandCatalog.match(identity("WH-1000XM5"))!
        XCTAssertNil(sony.accent(.light))
        XCTAssertNil(sony.accent(.dark))
        XCTAssertNotNil(BrandCatalog.match(identity("JBL Tour Pro 3"))!.accent(.light))
    }
}

final class BrandMatrixTests: XCTestCase {
    private func row(_ rows: [FeatureRow], _ id: String) -> FeatureRow? { rows.first { $0.id == id } }

    func testSonyModesFromMac() {
        let m = BrandCatalog.match(identity("WH-1000XM5"))!
        let rows = BrandFeatureMatrix.rows(match: m, adapterKind: .sony, batteryKnown: true)
        XCTAssertEqual(row(rows, "modes")?.badge, .fromMac)
        XCTAssertNil(row(rows, "modes")?.steps)
    }

    func testPlannedBrandSaysDoItOnTheHeadphones() {
        let m = BrandCatalog.match(identity("Galaxy Buds3 Pro"))!
        let rows = BrandFeatureMatrix.rows(match: m, adapterKind: .generic, batteryKnown: true)
        XCTAssertEqual(row(rows, "modes")?.badge, .planned)
        XCTAssertFalse(rows.contains { $0.badge == .fromMac }, "nothing claims Mac control")
    }

    func testStandardBrandModesOnDeviceWithSteps() {
        let m = BrandCatalog.match(identity("JBL Tour Pro 3"))!
        let rows = BrandFeatureMatrix.rows(match: m, adapterKind: .generic, batteryKnown: false)
        XCTAssertEqual(row(rows, "modes")?.badge, .onDevice)
        XCTAssertEqual(row(rows, "multipoint")?.badge, .macOS)
        XCTAssertEqual(row(rows, "battery")?.badge, .info, "battery not reported: no claim it is shown")
        XCTAssertNil(row(rows, "battery")?.steps, "a limit is not a how-to")
        XCTAssertNotNil(row(rows, "battery")?.note)
        XCTAssertEqual(row(rows, "fastPair")?.badge, .experimental)
        XCTAssertFalse(rows.contains { $0.badge == .fromMac })
    }

    /// Another adapter reads these headphones: turning on Fast Pair would change nothing.
    func testNoFastPairHintBesideAnotherBrandAdapter() {
        let m = BrandCatalog.match(identity("JBL Tour Pro 3"))!
        XCTAssertNil(row(BrandFeatureMatrix.rows(match: m, adapterKind: .jbl, batteryKnown: true), "fastPair"))
        XCTAssertNotNil(row(BrandFeatureMatrix.rows(match: m, adapterKind: .fastPair, batteryKnown: true), "fastPair"))
    }

    func testFastPairAdapterIsExperimental() {
        let m = BrandCatalog.match(identity("Pixel Buds Pro 2"))!
        let rows = BrandFeatureMatrix.rows(match: m, adapterKind: .fastPair, batteryKnown: true)
        XCTAssertEqual(row(rows, "modes")?.badge, .experimental)
        XCTAssertEqual(row(rows, "battery")?.badge, .shown)
    }

    func testBrandOnlyAsksForTheModel() {
        let m = BrandCatalog.match(identity("JBL Something New"))!
        let rows = BrandFeatureMatrix.rows(match: m, adapterKind: .generic, batteryKnown: false)
        XCTAssertEqual(rows.first?.id, "model")
        XCTAssertNil(row(rows, "modes"))
    }

    func testNoMacControlClaimOutsideSony() {
        for b in BrandCatalog.brands where b.id != "sony" {
            for model in b.models {
                let m = BrandMatch(brand: b, model: model, reason: .modelName(""))
                let rows = BrandFeatureMatrix.rows(match: m, adapterKind: .generic, batteryKnown: true)
                XCTAssertFalse(rows.contains { $0.badge == .fromMac }, model.id)
            }
        }
    }
}

final class BrandSelectionTests: XCTestCase {
    @MainActor
    func testLateFastPairModelCanCorrectAnExactName() {
        let device = identity("Acme Buds")
        let brand = fixtureBrands.first!
        let current = BrandMatch(brand: brand, model: brand.model(id: "acme-buds-1"),
                                 reason: .modelName("acme buds"))
        let updated = HeadphoneController.resolvedFastPairMatch(current: current, identity: device,
                                                                modelID: "abc123", chosenModelID: nil, in: fixtureBrands)
        XCTAssertEqual(updated?.model?.id, "acme-buds-2")
        XCTAssertEqual(updated?.reason, .fastPairModel("ABC123"))
        XCTAssertNil(HeadphoneController.resolvedFastPairMatch(current: current, identity: device, modelID: "abc123",
                                                               chosenModelID: "acme-buds-1", in: fixtureBrands))
        XCTAssertNil(HeadphoneController.resolvedFastPairMatch(current: current, identity: device, modelID: "FFFFFF",
                                                               chosenModelID: nil, in: fixtureBrands))
    }

    func testChoosingACandidate() {
        let m = BrandCatalog.match(identity("AirPods Pro"))!
        XCTAssertEqual(BrandSelection.choices(for: m).count, 3)
        XCTAssertEqual(BrandSelection.applying("apple-airpods-pro-3", to: m).model?.id, "apple-airpods-pro-3")
        XCTAssertNil(BrandSelection.applying(nil, to: m).model)
        XCTAssertNil(BrandSelection.applying("no-such-model", to: m).model)
    }

    func testUserChoiceWinsOverAnExactMatch() {
        let m = BrandCatalog.match(identity("WH-1000XM5"))!
        XCTAssertTrue(m.reason.isExact)
        XCTAssertFalse(m.isUserChoice)
        XCTAssertEqual(BrandSelection.choices(for: m).count, m.brand.models.count, "a renamed pair can be corrected")
        let chosen = BrandSelection.applying("sony-wh-1000xm4", to: m)
        XCTAssertEqual(chosen.model?.id, "sony-wh-1000xm4")
        XCTAssertTrue(chosen.isUserChoice)
        XCTAssertEqual(BrandSelection.applying(nil, to: m), m, "automatic")
    }

    @MainActor
    func testChosenModelSurvivesAnExactDeviceInfo() {
        // The user picked WH-1000XM4; the LE Device Information later says WH-1000XM5: their choice stays.
        let sony = BrandCatalog.brand(id: "sony")!
        let brandOnly = BrandMatch(brand: sony, model: nil, reason: .brandName("sony"))
        let info = BLEDeviceInfo(manufacturer: "Sony", model: "WH-1000XM5")
        let auto = HeadphoneController.refined(brandOnly, deviceInfo: info)!
        XCTAssertEqual(auto.model?.id, "sony-wh-1000xm5")
        let shown = BrandSelection.applying("sony-wh-1000xm4", to: auto)
        XCTAssertEqual(shown.model?.id, "sony-wh-1000xm4")
        XCTAssertTrue(shown.isUserChoice)
        XCTAssertTrue(BrandSelection.choices(for: shown).contains { $0.id == "sony-wh-1000xm4" })
    }

    func testDeviceInfoDoesNotGuessBetweenSameNamedModels() {
        // AirPods Pro 2 and 3 share the name: "AirPods Pro" alone names no single model.
        let info = BLEDeviceInfo(manufacturer: "Apple Inc.", model: "AirPods Pro")
        XCTAssertNil(BrandCatalog.match(deviceInfo: info))
    }

    func testBrandOnlyOffersEveryModel() {
        let m = BrandCatalog.match(identity("JBL Something New"))!
        XCTAssertFalse(m.reason.isExact)
        XCTAssertEqual(BrandSelection.choices(for: m).count, m.brand.models.count)
        XCTAssertEqual(BrandSelection.applying("jbl-tour-one-m2", to: m).model?.id, "jbl-tour-one-m2")
    }
}

@MainActor
final class DeviceSettingsTests: XCTestCase {
    private var suite: String!
    private var defaults: UserDefaults!

    override func setUp() {
        super.setUp()
        suite = "BrandTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
        super.tearDown()
    }

    func testOldStoredValueDecodesWithDefaults() throws {
        let s = try JSONDecoder().decode(DeviceSettings.self, from: Data(#"{"nickname":"Spor"}"#.utf8))
        XCTAssertEqual(s.nickname, "Spor")
        XCTAssertTrue(s.rememberVolume)
        XCTAssertFalse(s.useMacMicrophone)
        XCTAssertFalse(s.welcomed)
        XCTAssertEqual(s.connectSamples, [])
        XCTAssertNil(s.autoPull)
    }

    func testLearnedConnectTimeout() {
        var s = DeviceSettings()
        XCTAssertNil(s.learnedConnectTimeout)
        s.recordConnect(seconds: 3)
        XCTAssertNil(s.learnedConnectTimeout, "one sample is not enough")
        s.recordConnect(seconds: 4.04)
        XCTAssertEqual(s.connectSamples, [3, 4])
        XCTAssertEqual(s.learnedConnectTimeout, DeviceSettings.minTimeout, "never below the default 15 s")
        s.recordConnect(seconds: 8)
        XCTAssertEqual(s.learnedConnectTimeout, 19, "twice the slowest plus 3 s")
        s.recordConnect(seconds: 0.5)
        XCTAssertEqual(s.typicalConnectTime, 4)
        s.recordConnect(seconds: 200)
        XCTAssertEqual(s.connectSamples.count, 4, "absurd values are dropped")
        for _ in 0..<5 { s.recordConnect(seconds: 1) }
        XCTAssertEqual(s.connectSamples, [1, 1, 1, 1, 1], "keeps the newest five")
        XCTAssertEqual(s.learnedConnectTimeout, DeviceSettings.minTimeout)
        s.recordConnect(seconds: 60)
        XCTAssertEqual(s.learnedConnectTimeout, DeviceSettings.maxTimeout)
    }

    func testVolumeRestoreWaitsForTheOutput() {
        XCTAssertEqual(VolumeRestore.step(attempt: 0, connected: true, isOutput: true, remembered: 40,
                                          volumeChanged: false, watchedOutput: true), .apply(40))
        XCTAssertEqual(VolumeRestore.step(attempt: 0, connected: true, isOutput: false, remembered: 40,
                                          volumeChanged: false, watchedOutput: true), .wait)
        XCTAssertEqual(VolumeRestore.step(attempt: VolumeRestore.maxAttempts - 1, connected: true, isOutput: false,
                                          remembered: 40, volumeChanged: false, watchedOutput: true), .stop)
        XCTAssertEqual(VolumeRestore.step(attempt: 3, connected: false, isOutput: true, remembered: 40,
                                          volumeChanged: false, watchedOutput: true), .stop)
        XCTAssertEqual(VolumeRestore.step(attempt: 0, connected: true, isOutput: true, remembered: nil,
                                          volumeChanged: false, watchedOutput: true), .stop)
    }

    func testVolumeRestoreStopsAfterASystemChangeOrWhenOutputWasUnwatched() {
        for routed in [false, true] {
            XCTAssertEqual(VolumeRestore.step(attempt: 1, connected: true, isOutput: routed, remembered: 80,
                                              volumeChanged: true, watchedOutput: true), .stop)
        }
        XCTAssertEqual(VolumeRestore.step(attempt: 1, connected: true, isOutput: true, remembered: 80,
                                          volumeChanged: false, watchedOutput: false), .stop)
    }

    func testMicrophoneBelongsToTheseHeadphones() {
        let address = "11:22:33:AA:BB:CC"
        XCTAssertTrue(AudioDevices.isDevice(uid: "11-22-33-aa-bb-cc:input", bluetooth: true, of: address))
        XCTAssertTrue(AudioDevices.isDevice(uid: "11:22:33:AA:BB:CC:output", bluetooth: true, of: address))
        for uid in ["11-22-33-44-55-66:input", "BTMic", "prefix-11-22-33-AA-BB-CC:input", "11-22-33-AA-BB-CC0:input"] {
            XCTAssertFalse(AudioDevices.isDevice(uid: uid, bluetooth: true, of: address), uid)
        }
        XCTAssertFalse(AudioDevices.isDevice(uid: "11-22-33-AA-BB-CC:input", bluetooth: false, of: address))
        XCTAssertFalse(AudioDevices.isDevice(uid: nil, bluetooth: true, of: address))
    }

    func testVolumePollingDoesNotRecreateForgottenSettings() {
        let store = DeviceSettingsStore(defaults: defaults)
        let address = "AA:BB:CC:DD:EE:01"
        store.update(address) { $0.nickname = "Headphones" }
        store.rememberVolume(41.6, for: address)
        XCTAssertEqual(store[address].volume, 42)
        store.update(address) { $0.rememberVolume = false }
        store.rememberVolume(80, for: address)
        XCTAssertEqual(store[address].volume, 42)
        store.forget(address)
        store.rememberVolume(80, for: address)
        XCTAssertNil(DeviceSettingsStore(defaults: defaults).all[address])
        // Set by the user after the reset: the switch is on again, so this one counts.
        store.rememberVolume(30, for: address, changed: true)
        XCTAssertEqual(DeviceSettingsStore(defaults: defaults)[address].volume, 30)
        store.update(address) { $0.rememberVolume = false }
        store.rememberVolume(50, for: address, changed: true)
        XCTAssertEqual(store[address].volume, 30, "switched off")
    }

    func testStorePersistsPerAddress() {
        let store = DeviceSettingsStore(defaults: defaults)
        store.update("aa-bb-cc-dd-ee-01") {
            $0.nickname = "Spor kulaklığım"
            $0.useMacMicrophone = true
            $0.volume = 42
        }
        store.update("") { $0.nickname = "ignored" }
        let reloaded = DeviceSettingsStore(defaults: defaults)
        XCTAssertEqual(reloaded["AA:BB:CC:DD:EE:01"].nickname, "Spor kulaklığım")
        XCTAssertTrue(reloaded["AA:BB:CC:DD:EE:01"].useMacMicrophone)
        XCTAssertEqual(reloaded["AA:BB:CC:DD:EE:01"].volume, 42)
        XCTAssertEqual(reloaded.all.count, 1)
        XCTAssertEqual(reloaded.displayName(address: "AA:BB:CC:DD:EE:01", fallback: "WH-1000XM5"), "Spor kulaklığım")
        XCTAssertEqual(reloaded.displayName(address: "AA:BB:CC:DD:EE:02", fallback: "WH-1000XM5"), "WH-1000XM5")

        reloaded.forget("AA:BB:CC:DD:EE:01")
        XCTAssertNil(DeviceSettingsStore(defaults: defaults)["AA:BB:CC:DD:EE:01"].nickname)
    }

    func testBlankNicknameFallsBack() {
        let store = DeviceSettingsStore(defaults: defaults)
        store.update("AA:BB:CC:DD:EE:01") { $0.nickname = "   " }
        XCTAssertEqual(store.displayName(address: "AA:BB:CC:DD:EE:01", fallback: "Buds"), "Buds")
    }

    func testEffectiveAutoPullOrder() {
        let store = DeviceSettingsStore(defaults: defaults)
        let airpods = BrandCatalog.match(identity("AirPods Pro"))
        let jbl = BrandCatalog.match(identity("JBL Tour Pro 3"))
        let addr = "AA:BB:CC:DD:EE:01"
        XCTAssertFalse(store.effectiveAutoPull(address: addr, brand: airpods, global: true), "Apple default off")
        XCTAssertTrue(store.effectiveAutoPull(address: addr, brand: jbl, global: true), "follows the global switch")
        XCTAssertFalse(store.effectiveAutoPull(address: addr, brand: jbl, global: false))
        XCTAssertTrue(store.effectiveAutoPull(address: addr, brand: nil, global: true))
        store.update(addr) { $0.autoPull = true }
        XCTAssertTrue(store.effectiveAutoPull(address: addr, brand: airpods, global: false), "the device's own choice wins")
    }
}

final class MainTabTests: XCTestCase {
    func testBrandScreenOnlyWithoutFullControl() {
        XCTAssertTrue(MainTab.visible(for: .basic).contains(.device))
        XCTAssertFalse(MainTab.visible(for: .basic).contains(.profiles))
        XCTAssertFalse(MainTab.visible(for: .full).contains(.device), "Sony keeps its own tabs")
        XCTAssertTrue(MainTab.visible(for: .full).contains(.profiles))
        XCTAssertTrue(MainTab.visible(for: .basic.union(.noiseControl)).contains(.profiles))
    }
}

/// A brand demo runs on the generic layer: its badge is the model's own badge from the catalog.
@MainActor
final class BrandDemoBadgeTests: XCTestCase {
    func testConnectedSonyBadgeUsesProductIDInBothRenameDirections() {
        let hp = HeadphoneController()
        hp.prepareSony(identity: identity("WH-1000XM5", vid: 0x054C, pid: 0x0D75))
        hp.state = .connected
        XCTAssertEqual(hp.supportBadge, .experimental)
        hp.chooseModel("sony-wh-1000xm5")
        XCTAssertEqual(hp.supportBadge, .experimental)
        hp.prepareSony(identity: identity("WH-1000XM4", vid: 0x054C, pid: 0x0DF0))
        hp.state = .connected
        XCTAssertEqual(hp.supportBadge, .tested)
        hp.forgetDeviceSettings()
    }

    func testDemoShowsTheCatalogBadge() {
        let hp = HeadphoneController()
        for (brand, model, badge) in [("sony", "sony-wf-1000xm4", SupportBadge.experimental),
                                      ("bose", "bose-qc-ultra-headphones-2nd-gen", .experimental),
                                      ("jbl", "jbl-tour-pro-3", .macOS),
                                      ("sennheiser", "sennheiser-momentum-4-wireless", .experimental)] {
            hp.startDemo(brandID: brand, modelID: model)
            XCTAssertEqual(hp.brandMatch?.model?.id, model)
            XCTAssertEqual(hp.supportBadge, badge, model)
        }
        hp.genericAdapter?.deactivate()
        hp.isDemo = false   // stopDemo() would scan paired Bluetooth devices
    }

    func testDemoVolumeDoesNotReadOrWriteTheMacOutput() {
        let hp = HeadphoneController()
        hp.startDemo()
        var writes = 0
        hp.setSystemVolume(25) { _ in writes += 1; return nil }
        hp.readSystemVolume()
        XCTAssertEqual(hp.systemVolume, 25)
        XCTAssertEqual(writes, 0)
        hp.isDemo = false
        hp.setSystemVolume(40) { _ in writes += 1; return nil }
        XCTAssertEqual(writes, 1)
    }

    /// Buttons that were enabled in the demo and did nothing.
    func testTheDemosDeviceButtonsWork() throws {
        let hp = HeadphoneController()
        hp.startDemo()
        defer { hp.leaveDemo() }
        func playing() -> [String] { hp.pairedDevices.filter(\.playing).map(\.name) }
        hp.releaseToPhone()
        XCTAssertEqual(playing(), ["iPhone"])
        hp.playOnMac()
        XCTAssertEqual(playing(), ["MacBook"])
        let iPad = try XCTUnwrap(hp.pairedDevices.first { $0.name == "iPad" })
        hp.connectDevice(iPad)
        XCTAssertEqual(hp.pairedDevices.map(\.connected), [true, true, true])
        hp.disconnectDevice(iPad)
        XCTAssertEqual(hp.pairedDevices.map(\.connected), [true, true, false])
        hp.unpairDevice(iPad)
        XCTAssertEqual(hp.pairedDevices.map(\.name), ["MacBook", "iPhone"])
        hp.disconnectDevice(try XCTUnwrap(hp.thisMacInDeviceList))
        hp.playOnMac()
        XCTAssertEqual(hp.thisMacInDeviceList?.connected, true, "what plays is connected")
        hp.unpairDevice(try XCTUnwrap(hp.thisMacInDeviceList))
        XCTAssertNil(hp.thisMacInDeviceList, "the iPhone is not this Mac")
        XCTAssertEqual(hp.state, .connected)
        XCTAssertFalse(UniversalHandoffClock.shared.releasedToPhone, "nothing real was given away")
    }

    /// In a brand demo both handoff buttons did nothing. They go through the real adapter now.
    func testTheBrandDemosHandoffButtonsWork() async {
        HeadphoneController.previewMode = true
        let hp = HeadphoneController()
        hp.startDemo(brandID: "jbl", modelID: "jbl-tour-pro-3")
        defer { hp.leaveDemo() }
        XCTAssertEqual(hp.state, .connected)
        let level = hp.battery
        XCTAssertNotNil(level)

        hp.playOnMac()                                          // already here: the demo says where the sound goes
        XCTAssertEqual(hp.state, .connected)
        XCTAssertTrue(hp.demoNote?.contains("Tour Pro 3") == true, hp.demoNote ?? "nothing happened")

        hp.releaseToPhone()
        XCTAssertEqual(hp.state, .disconnected("Kulaklık telefona bırakıldı."))
        XCTAssertNil(hp.battery)
        XCTAssertNil(hp.demoNote)
        XCTAssertTrue(hp.isDemo, "the demo goes on")
        XCTAssertFalse(UniversalHandoffClock.shared.releasedToPhone, "nothing real was given away")

        hp.playOnMac()
        XCTAssertEqual(hp.state, .connecting)
        let back = await hp.waitUntilConnected(4)
        XCTAssertTrue(back)
        XCTAssertEqual(hp.battery, level)
        XCTAssertNotNil(hp.demoNote)
        XCTAssertFalse(hp.logLines.contains { $0.contains("⚠︎") }, hp.logLines.joined(separator: "\n"))
    }

    /// "Connect" and "Cancel" while the demo's headphones are away stay in the demo and off the real headphones.
    func testConnectAndCancelInABrandDemoStayInTheDemo() {
        HeadphoneController.previewMode = true
        let hp = HeadphoneController()
        hp.userDisconnected = true      // should "Cancel" ever end the demo again, it must not connect real headphones here
        let real = PagedDevice()
        let looks = withPairedHeadphones([real]) {
            hp.startDemo(brandID: "bose")
            hp.releaseToPhone()
            hp.connectChosen()
            XCTAssertEqual(hp.state, .connecting)
            XCTAssertTrue(hp.audioDevices.isEmpty, "the paired headphones were not even listed")
            hp.disconnect()
            XCTAssertTrue(hp.isDemo)
            XCTAssertEqual(hp.state, .disconnected("Bağlantı kesildi."))
            hp.leaveDemo()
        }
        XCTAssertEqual(looks, 0, "the demo looked for the real headphones")
        XCTAssertEqual(real.targets.count + real.blockingPages, 0, "the demo connected the real headphones")
    }

    /// Runs `body` with these as the Mac's paired headphones and counts how often they were looked up. The real list
    /// is not read: it differs from Mac to Mac, and macOS ends a test process that reads it without permission.
    private func withPairedHeadphones(_ devices: [IOBluetoothDevice], _ body: () -> Void) -> Int {
        var looks = 0
        let list: @convention(block) (AnyObject) -> NSArray = { _ in looks += 1; return devices as NSArray }
        let method = class_getClassMethod(IOBluetoothDevice.self, #selector(IOBluetoothDevice.pairedDevices))!
        let original = method_setImplementation(method, imp_implementationWithBlock(list))
        defer { method_setImplementation(method, original) }
        body()
        return looks
    }

    /// "The Headphones tab has the steps" was said for 193 models without any.
    func testTheWelcomePromisesStepsOnlyWhereThereAreSome() {
        let with = BrandFeatureMatrix.modesHint(names: "ANC", hasSteps: true)
        let without = BrandFeatureMatrix.modesHint(names: "ANC", hasSteps: false)
        XCTAssertNotEqual(with, without)
        XCTAssertTrue(without.hasPrefix("ANC\n"))
        let models = BrandCatalog.brands.flatMap(\.models).filter(\.hasNoiseControl)
        XCTAssertTrue(models.contains { $0.buttonSteps?.switchMode == nil })
        XCTAssertTrue(models.contains { $0.buttonSteps?.switchMode != nil })
    }

    func testDemoSwitchMovesPlaybackLocally() {
        let hp = HeadphoneController()
        hp.startDemo()
        let iPhone = try! XCTUnwrap(hp.pairedDevices.first { $0.name == "iPhone" })
        hp.switchPlayback(to: iPhone)
        XCTAssertEqual(hp.pairedDevices.filter(\.playing).map(\.name), ["iPhone"])
        XCTAssertEqual(hp.pairedDevices.filter(\.connected).count, 2)
        hp.isDemo = false
    }

    func testDemoTourFitsAnAppPreview() {
        let times = DemoTour.steps(HeadphoneController()).map(\.0)
        XCTAssertEqual(times, times.sorted())
        XCTAssertLessThanOrEqual(times.last ?? 0, 27)   // App Store previews run 15–30 s
    }

    func testLateModelUpdatesAnOpenWelcome() throws {
        let hp = HeadphoneController()
        var device = identity("Sony Headphones")
        device.address = UUID().uuidString
        defer { DeviceSettingsStore.shared.forget(device.address) }
        hp.prepareSony(identity: device)
        hp.state = .connected

        XCTAssertEqual(hp.welcomeMatch?.brand.id, "sony")
        XCTAssertNil(hp.welcomeMatch?.model)
        let exact = try XCTUnwrap(BrandCatalog.match(identity("WH-1000XM5")))
        hp.applyDiscoveredBrandMatch(exact)

        XCTAssertEqual(hp.welcomeMatch?.model?.id, "sony-wh-1000xm5")
        XCTAssertEqual(hp.welcomeAddress, device.address)
        XCTAssertFalse(hp.currentDeviceSettings.welcomed)
        hp.markWelcomed()
        hp.applyDiscoveredBrandMatch(exact)
        XCTAssertTrue(hp.currentDeviceSettings.welcomed)
        XCTAssertNil(hp.welcomeMatch)
    }
}
