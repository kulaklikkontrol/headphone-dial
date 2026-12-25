import XCTest

/// Unsupported system languages (e.g. pt-BR) fall back to the development region, so it must be
/// English, not Turkish (TestFlight feedback 27.11.2026). Turkish keeps working through tr.lproj.
final class LocalizationFallbackTests: XCTestCase {
    private let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()

    private func plist(_ path: String) throws -> [String: Any] {
        let data = try Data(contentsOf: root.appendingPathComponent(path))
        return try XCTUnwrap(PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any])
    }

    private func keys(_ lang: String, _ table: String) throws -> Set<String> {
        let url = root.appendingPathComponent("Resources/\(lang).lproj/\(table).strings")
        let dict = try XCTUnwrap(NSDictionary(contentsOf: url) as? [String: String], "\(lang)/\(table)")
        return Set(dict.keys)
    }

    func testDevelopmentRegionIsEnglish() throws {
        XCTAssertEqual(try plist("Info.plist")["CFBundleDevelopmentRegion"] as? String, "en")
        XCTAssertEqual(try plist("Widgets/Info.plist")["CFBundleDevelopmentRegion"] as? String, "en")
        let spec = try String(contentsOf: root.appendingPathComponent("project.yml"), encoding: .utf8)
        XCTAssertTrue(spec.contains("developmentLanguage: en"))
    }

    func testUnsupportedLanguageFallsBackToEnglish() throws {
        let locs = try XCTUnwrap(try plist("Info.plist")["CFBundleLocalizations"] as? [String])
        XCTAssertTrue(locs.contains("en") && locs.contains("tr"))
        XCTAssertFalse(locs.contains("pt-BR") || locs.contains("pt"))
    }

    func testAppHasOneNameInEveryLanguage() throws {
        let app = try plist("Info.plist"), widgets = try plist("Widgets/Info.plist")
        XCTAssertEqual(app["CFBundleDisplayName"] as? String, "Headphone Dial")
        XCTAssertEqual(app["CFBundleName"] as? String, "Headphone Dial")
        XCTAssertEqual(widgets["CFBundleDisplayName"] as? String, "Headphone Dial")
        // Finder shows the display name only when the file has the same name.
        let spec = try String(contentsOf: root.appendingPathComponent("project.yml"), encoding: .utf8)
        XCTAssertTrue(spec.contains("WRAPPER_NAME: Headphone Dial.app"))
        for lang in try XCTUnwrap(app["CFBundleLocalizations"] as? [String]) {
            for table in ["InfoPlist", "Localizable"] {
                let url = root.appendingPathComponent("Resources/\(lang).lproj/\(table).strings")
                guard let strings = NSDictionary(contentsOf: url) as? [String: String] else {
                    XCTAssertEqual("\(lang)/\(table)", "tr/Localizable", "only the source language has no table")
                    continue
                }
                if table == "InfoPlist" {
                    XCTAssertEqual(strings["CFBundleDisplayName"], "Headphone Dial", lang)
                    XCTAssertEqual(strings["CFBundleName"], "Headphone Dial", lang)
                }
                for (key, value) in strings {
                    for old in ["Headphone Control", "Headphone-Control", "Kulaklık Kontrol"] {
                        XCTAssertFalse(key.contains(old) || value.contains(old), "\(lang): \(value)")
                    }
                }
            }
        }
    }

    func testEveryLanguageHasAllTables() throws {
        let locs = try XCTUnwrap(try plist("Info.plist")["CFBundleLocalizations"] as? [String])
        let shortcuts = try keys("en", "AppShortcuts")
        XCTAssertFalse(shortcuts.isEmpty)
        for lang in locs {
            XCTAssertEqual(try keys(lang, "AppShortcuts"), shortcuts, "\(lang) AppShortcuts")
            XCTAssertFalse(try keys(lang, "InfoPlist").isEmpty, "\(lang) InfoPlist")
        }
        // Turkish phrases are the source: identity table, so Siri/Shortcuts stay Turkish.
        let tr = try XCTUnwrap(NSDictionary(contentsOf: root.appendingPathComponent("Resources/tr.lproj/AppShortcuts.strings")) as? [String: String])
        for (k, v) in tr { XCTAssertEqual(k, v) }
    }

    private func table(_ lang: String) throws -> [String: String] {
        try XCTUnwrap(NSDictionary(contentsOf: root.appendingPathComponent("Resources/\(lang).lproj/Localizable.strings")) as? [String: String])
    }

    /// Every Turkish text in the code needs a translation, or it shows up in Turkish in every language
    /// (1.7 shipped nine of these). Covers string literals with a Turkish letter and every `L("…")`.
    func testEveryTurkishTextInTheCodeIsTranslated() throws {
        let en = try table("en")
        let literal = try NSRegularExpression(pattern: #"(\bL\(|localized: )?"((?:[^"\\]|\\.)*)""#)
        let turkish = CharacterSet(charactersIn: "çğıöşüÇĞİÖŞÜ")
        // Not shown: words the diagnostics report recognises in Bluetooth names.
        let skippedFiles: Set<String> = ["Diagnostics.swift", "BrandData.generated.swift"]
        var missing: [String] = []
        for dir in ["Sources", "Shared", "Widgets"] {
            for name in try FileManager.default.contentsOfDirectory(atPath: root.appendingPathComponent(dir).path).sorted()
            where name.hasSuffix(".swift") {
                let text = try String(contentsOf: root.appendingPathComponent("\(dir)/\(name)"), encoding: .utf8)
                for (n, line) in text.components(separatedBy: "\n").enumerated() {
                    let code = line.components(separatedBy: " // ")[0].components(separatedBy: "   //")[0]
                    if code.trimmingCharacters(in: .whitespaces).hasPrefix("//") { continue }
                    for m in literal.matches(in: code, range: NSRange(code.startIndex..., in: code)) {
                        let raw = String(code[Range(m.range(at: 2), in: code)!])
                        guard !raw.contains("\\(") else { continue }   // interpolated: App Shortcuts have their own table
                        let key = raw.replacingOccurrences(of: "\\\"", with: "\"").replacingOccurrences(of: "\\n", with: "\n")
                        let localized = m.range(at: 1).location != NSNotFound
                        guard localized || (key.rangeOfCharacter(from: turkish) != nil && !skippedFiles.contains(name)) else { continue }
                        if en[key] == nil { missing.append("\(dir)/\(name):\(n + 1) \(key)") }
                    }
                }
            }
        }
        XCTAssertEqual(missing, [])
    }

    func testLanguagesHaveTheSameKeysAndPlaceholders() throws {
        let spec = try NSRegularExpression(pattern: #"%(?:\d+\$)?[-+0#]*\d*(?:\.\d+)?(?:l{0,2}[duxX]|@|f|%)"#)
        func specs(_ s: String) -> [String] {
            spec.matches(in: s, range: NSRange(s.startIndex..., in: s)).map {
                String(s[Range($0.range, in: s)!]).replacingOccurrences(of: #"\d+\$"#, with: "", options: .regularExpression)
            }.sorted()
        }
        let en = try table("en")
        for lang in ["de", "fr", "es", "it", "ja", "zh-Hans"] {
            XCTAssertEqual(Set(try table(lang).keys), Set(en.keys), lang)
        }
        for lang in ["en", "de", "fr", "es", "it", "ja", "zh-Hans"] {
            for (key, value) in try table(lang) {
                XCTAssertFalse(value.isEmpty, "\(lang): \(key)")
                XCTAssertEqual(specs(value), specs(key), "\(lang): \(key)")
            }
        }
    }

    /// "Açık" is both "Light" and "On": the appearance has its own key, shown as "Açık" in Turkish.
    func testLightAndOnAreSeparate() throws {
        let en = try table("en")
        XCTAssertEqual(en["Açık"], "On")
        XCTAssertEqual(en["Açık (görünüm)"], "Light")
        XCTAssertEqual(try table("tr"), ["Açık (görünüm)": "Açık"])
    }

    func testBuiltInProfileNameFollowsTheLanguage() throws {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".bundle")
        defer { try? FileManager.default.removeItem(at: dir) }
        for lang in ["en", "de"] {
            let to = dir.appendingPathComponent("\(lang).lproj")
            try FileManager.default.createDirectory(at: to, withIntermediateDirectories: true)
            try FileManager.default.copyItem(at: root.appendingPathComponent("Resources/\(lang).lproj/Localizable.strings"),
                                             to: to.appendingPathComponent("Localizable.strings"))
        }
        let bundle = try XCTUnwrap(Bundle(url: dir))
        let current = bundle.localizedString(forKey: "Ofis", value: nil, table: nil)
        for saved in ["Ofis", try XCTUnwrap(try table("de")["Ofis"]), try XCTUnwrap(try table("en")["Ofis"])] {
            let p = HeadphoneProfile(name: saved, symbol: "briefcase.fill", noiseMode: .noiseCancelling)
            XCTAssertEqual(HeadphoneProfile.relocalized(p, bundle: bundle).name, current)
        }
        let renamed = HeadphoneProfile(name: "Benim ofisim", symbol: "briefcase.fill", noiseMode: .noiseCancelling)
        XCTAssertEqual(HeadphoneProfile.relocalized(renamed, bundle: bundle).name, "Benim ofisim")
    }

    // MARK: Menu bar app

    func testAppIsAMenuBarAppUnlessTheUserAsksForTheDock() throws {
        XCTAssertEqual(try plist("Info.plist")["LSUIElement"] as? Bool, true)
        let suite = "dock-\(UUID().uuidString)"
        let d = try XCTUnwrap(UserDefaults(suiteName: suite))
        defer { d.removePersistentDomain(forName: suite) }
        XCTAssertEqual(AppPresence.policy(defaults: d), .accessory)
        d.set(true, forKey: AppPresence.dockIconKey)
        XCTAssertEqual(AppPresence.policy(defaults: d), .regular)
    }

    /// Notch Macs drop menu bar items that do not fit (user report): the percentage can be turned off,
    /// and opening the app again shows the window even when its icon is hidden.
    @MainActor
    func testMenuBarItemCanBeNarrowAndTheWindowOpensWithoutIt() throws {
        XCTAssertNotNil(AppPresence.menuBarText(battery: 72, connected: true, showsBattery: true))
        XCTAssertNil(AppPresence.menuBarText(battery: 72, connected: true, showsBattery: false))
        XCTAssertNil(AppPresence.menuBarText(battery: 72, connected: false, showsBattery: true))
        XCTAssertNil(AppPresence.menuBarText(battery: nil, connected: true, showsBattery: true))
        let app = try String(contentsOf: root.appendingPathComponent("Sources/App.swift"), encoding: .utf8)
        let reopen = try XCTUnwrap(app.range(of: "applicationShouldHandleReopen"))
        XCTAssertTrue(app[reopen.upperBound...].prefix(250).contains("AppPresence.showMainWindow()"))
        XCTAssertTrue(app.contains("AppPresence.openMainWindow = { openWindow(id: \"main\") }"))
    }

    /// "Tiz Artırma" and "Bas Artırma" stayed Turkish in the English app (user report).
    func testEqualizerPresetsAndModesAreTranslatedInEveryLanguage() throws {
        let source = try String(contentsOf: root.appendingPathComponent("Sources/ListeningSettings.swift"), encoding: .utf8)
        let sameInTurkish: Set<String> = ["Akustik", "Manuel"]      // German / French use the same word
        for lang in ["en", "de", "fr", "es", "it", "ja", "zh-Hans"] {
            let texts = try table(lang)
            for name in ["Kapalı", "Akustik", "Parlak", "Heyecanlı", "Yumuşak", "Rahat", "Vokal", "Tiz Artırma", "Bas Artırma",
                         "Konuşma", "Güçlü", "Net", "Sert", "Hafif", "Manuel", "Özel %d", "Gürültü Engelleme", "Ortam Sesi", "Bas", "Tiz"] {
                let value = try XCTUnwrap(texts[name], "\(lang): \(name)")
                if !sameInTurkish.contains(name) { XCTAssertNotEqual(value, name, lang) }
                XCTAssertNil(value.rangeOfCharacter(from: CharacterSet(charactersIn: "ğışĞİŞ")), "\(lang): \(value)")
            }
        }
        for preset in EqualizerPreset.xm5Defaults + EqualizerPreset.xm6Defaults {
            XCTAssertFalse(preset.title.hasPrefix("EQ "), "preset \(preset.number) has a name")
        }
        XCTAssertTrue(source.contains("return L(name)"))
    }
}
