import XCTest

/// The brands' button steps were English in every app language but Turkish.
final class BrandStepsTests: XCTestCase {
    private static let languages = ["de", "fr", "es", "it", "ja", "zh-Hans"]
    private static let resources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Resources")

    /// Every instruction the app can show, with the names of its brand's modes and models.
    private static let steps: [String: Set<String>] = {
        var out: [String: Set<String>] = [:]
        for brand in BrandCatalog.brands {
            for t in [brand.pairingMode, brand.multipointHowTo].compactMap({ $0 }) { out[t.en, default: []].formUnion([]) }
            for m in brand.models {
                for t in [m.buttonSteps?.switchMode, m.buttonSteps?.pairing, m.buttonSteps?.multipoint].compactMap({ $0 }) {
                    out[t.en, default: []].insert(m.name)
                }
            }
        }
        return out
    }()

    private func bundle(_ language: String) throws -> Bundle {
        try XCTUnwrap(Bundle(url: Self.resources.appendingPathComponent("\(language).lproj")), language)
    }

    private func digits(_ s: String) -> [String] {
        s.components(separatedBy: CharacterSet.decimalDigits.inverted).filter { !$0.isEmpty }.sorted()
    }

    func testEveryStepIsTranslated() throws {
        XCTAssertGreaterThan(Self.steps.count, 250)
        for language in Self.languages {
            let bundle = try bundle(language)
            for english in Self.steps.keys {
                let text = BrandText.steps(english, in: bundle)
                XCTAssertNotEqual(text, english, "\(language): not translated")
                XCTAssertEqual(digits(text), digits(english), "\(language): \(text)")
            }
        }
    }

    /// Names on the headphones, in the brand's app and on the box stay as the brand writes them.
    func testButtonModeAndModelNamesStay() throws {
        let names = ["NC/AMBIENT", "NC/AMB", "CUSTOM", "Ambient Aware", "TalkThru", "TrueTransparency™", "HearThrough", "Environment Mode",
                     "Stay-Aware", "Ambient Sound Mode", "Power/Bluetooth", "Multi-function", "Roller", "MFB", "ANC", "Transparency",
                     "[Connect to 2 devices simultaneously]", "Sony | Sound Connect", "Google Pixel Buds", "HUAWEI Audio Connect", "Nothing X",
                     "HeyMelody", "Galaxy Wearable", "soundcore", "Technics Audio Connect", "Xiaomi Earbuds", "Jabra Sound+", "LDAC"]
        for language in Self.languages {
            let bundle = try bundle(language)
            for (english, models) in Self.steps {
                let text = BrandText.steps(english, in: bundle)
                for name in names + models where english.contains(name) {
                    XCTAssertTrue(text.contains(name), "\(language): \(name) in \(text)")
                }
            }
        }
    }

    /// English is the catalog's own text; what no table knows stays English.
    func testEnglishStaysTheCatalogsText() throws {
        for english in Self.steps.keys { XCTAssertEqual(BrandText.steps(english, in: try bundle("en")), english) }
        XCTAssertEqual(BrandText.steps("Press the new button.", in: try bundle("de")), "Press the new button.")
    }

    func testNoScreenShowsTheUntranslatedSteps() throws {
        let sources = Self.resources.deletingLastPathComponent().appendingPathComponent("Sources")
        for file in ["BrandPresentation.swift", "BrandViews.swift"] {
            let text = try String(contentsOf: sources.appendingPathComponent(file), encoding: .utf8)
            for name in ["switchMode", "pairing", "multipoint", "pairingMode", "multipointHowTo"] {
                XCTAssertFalse(text.contains("\(name)?.text"), "\(file): \(name)")
            }
        }
    }
}
