import XCTest

/// 1.8 (29): the app can be used with VoiceOver.
@MainActor
final class AccessibilityTests: XCTestCase {
    func testAnEqualizerBandTakesWholeStepsInsideItsRange() {
        XCTAssertEqual(VerticalBand.snapped(1.4, range: 10), 1)
        XCTAssertEqual(VerticalBand.snapped(11, range: 10), 10)
        XCTAssertEqual(VerticalBand.snapped(-7, range: 6), -6)
        XCTAssertEqual(VerticalBand.snapped(-0.6, range: 6), -1)
    }

    func testAnEqualizerBandReadsItsSign() {
        XCTAssertEqual(VerticalBand.valueText(3), "+3")
        XCTAssertEqual(VerticalBand.valueText(0), "0")
        XCTAssertEqual(VerticalBand.valueText(-4), "-4")
    }

    /// A switch with an empty title is read as "switch" and nothing else; buttons that show only a symbol need a name.
    func testNoControlIsLeftWithoutAName() throws {
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Sources")
        let files = try FileManager.default.contentsOfDirectory(at: sources, includingPropertiesForKeys: nil).filter { $0.pathExtension == "swift" }
        XCTAssertGreaterThan(files.count, 20)
        let symbolOnly = try NSRegularExpression(pattern: #"label:\s*\{\s*Image\(systemName:[^{}]*?\)\s*\}"#)
        for file in files {
            let text = try String(contentsOf: file, encoding: .utf8)
            for control in ["Toggle(\"\"", "Slider(\"\"", "Picker(\"\"", "Button(\"\""] {
                XCTAssertFalse(text.contains(control), "\(file.lastPathComponent): \(control)")
            }
            for match in symbolOnly.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                let range = Range(match.range, in: text)!
                // The name is inside the label or among the button's own modifiers, the lines after it that start with a dot.
                let modifiers = text[range.upperBound...].split(separator: "\n", omittingEmptySubsequences: false).dropFirst()
                    .map { $0.trimmingCharacters(in: .whitespaces) }.prefix { $0.hasPrefix(".") }
                let found = text[range] + modifiers.joined(separator: "\n")
                XCTAssertTrue(found.contains("accessibilityLabel"), "\(file.lastPathComponent): \(found)")
            }
        }
    }

    /// The twelve symbols of the profile editor, in every language, and no two alike.
    func testEveryProfileSymbolHasItsOwnNameInEveryLanguage() throws {
        let names = HeadphoneProfile.symbols.map(HeadphoneProfile.symbolName)
        for (symbol, name) in zip(HeadphoneProfile.symbols, names) { XCTAssertNotEqual(symbol, name) }
        XCTAssertEqual(Set(names).count, 12)
        let resources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Resources")
        for language in ["en", "de", "fr", "es", "it", "ja", "zh-Hans"] {
            let table = try XCTUnwrap(NSDictionary(contentsOf: resources.appendingPathComponent("\(language).lproj/Localizable.strings")) as? [String: String])
            let translated = names.compactMap { table[$0] }
            XCTAssertEqual(Set(translated).count, 12, language)
        }
    }

    func testTheMenuBarIconSaysWhatItShows() {
        func text(_ connected: Bool, _ mode: ListeningMode?, _ battery: Int?, _ shown: Bool) -> String {
            AppPresence.menuBarDescription(connected: connected, mode: mode, battery: battery, showsBattery: shown)
        }
        XCTAssertEqual(text(false, .ambient, 50, false), "Headphone Dial, " + L("Bağlı değil"))
        XCTAssertEqual(text(true, .ambient, 50, true), "Headphone Dial, " + ListeningMode.ambient.title)
        XCTAssertEqual(text(true, .noiseCancelling, 50, false), "Headphone Dial, " + ListeningMode.noiseCancelling.title + ", " + percentText(50))
        XCTAssertEqual(text(true, nil, nil, false), "Headphone Dial, " + L("Bağlı"))
    }

    /// A symbol alone is read by its drawing's name ("Paste", "Bolt"): it needs a name or is hidden.
    func testSymbolsInTheWidgetAndTheReportRowAreNamedOrHidden() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        for file in ["Widgets/HeadphoneWidgets.swift", "Sources/DiagnosticsViews.swift"] {
            let text = try String(contentsOf: root.appendingPathComponent(file), encoding: .utf8)
            for line in text.components(separatedBy: "\n") where line.contains("Image(systemName: \"") {
                XCTAssertTrue(line.contains(".accessibilityLabel(") || line.contains(".accessibilityHidden(true)"), "\(file): \(line)")
            }
        }
    }
}
