import SwiftUI
import XCTest

/// 1.8 (28): long translations in the settings forms must not be cut in the narrowest window.
@MainActor
final class RowLayoutTests: XCTestCase {
    /// The width of a form row in the main window: 520 points wide at least.
    private let narrowestRow: CGFloat = 460

    func testLabelStaysBesideTheControlOnlyWhileBothAreReadable() {
        func beside(_ width: CGFloat, _ label: CGFloat, _ control: CGFloat) -> Bool {
            RoomyRow.isSideBySide(width: width, label: label, control: control, spacing: 12, minLabelWidth: 150)
        }
        XCTAssertTrue(beside(460, 100, 340), "Both fit on one line")
        XCTAssertTrue(beside(460, 300, 290), "A long label wraps beside the control")
        XCTAssertFalse(beside(460, 170, 320), "Too little is left for a long label")
        XCTAssertFalse(beside(460, 80, 420), "Too little is left for a short label")
    }

    private func height(_ label: CGFloat, _ control: CGFloat, width: CGFloat) -> CGSize {
        NSHostingController(rootView: RoomyRow(spacing: 12, lineSpacing: 5) {
            Color.red.frame(width: label, height: 16)
            Color.blue.frame(width: control, height: 22)
        }).sizeThatFits(in: CGSize(width: width, height: 1000))
    }

    func testRowGrowsByOneLineWhenTheControlMovesBelow() {
        XCTAssertEqual(height(100, 200, width: 460), CGSize(width: 460, height: 22))
        XCTAssertEqual(height(170, 320, width: 460), CGSize(width: 460, height: 16 + 5 + 22))
    }

    private func table(_ language: String) throws -> [String: String] {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        return try XCTUnwrap(NSDictionary(contentsOf: root.appendingPathComponent("Resources/\(language).lproj/Localizable.strings")) as? [String: String])
    }

    private func menuWidth(_ title: String) -> CGFloat {
        let button = NSPopUpButton(frame: .zero, pullsDown: false)
        button.addItem(withTitle: title)
        return button.intrinsicContentSize.width
    }

    /// The control gets the width it asks for, so every choice must fit the row on its own.
    func testEveryChoiceOfTheSettingsMenusFitsTheNarrowestWindow() throws {
        let cycles = ["Gürültü Engelleme → Ortam Sesi → Kapalı", "Gürültü Engelleme ↔ Ortam Sesi",
                      "Gürültü Engelleme ↔ Kapalı", "Ortam Sesi ↔ Kapalı"]
        for language in ["tr", "en", "de", "fr", "es", "it", "ja", "zh-Hans"] {
            let texts = try table(language)
            func text(_ key: String) throws -> String { language == "tr" ? texts[key] ?? key : try XCTUnwrap(texts[key], key) }
            var choices = try cycles.map(text)
            for format in ["Genel ayar (%@)", "Marka varsayılanı (%@)"] {
                for state in ["Açık", "Kapalı"] {
                    choices.append(String(format: try text(format), try text(state)))
                }
            }
            for choice in choices {
                XCTAssertLessThanOrEqual(menuWidth(choice), narrowestRow, "\(language): \(choice)")
            }
        }
    }

    // MARK: Profile buttons in the menu, 1.8 (46)

    /// The menu is 340 points wide with a margin of 16 on both sides.
    private let menuRow: CGFloat = 308

    private func profiles(_ names: [String]) -> [HeadphoneProfile] {
        names.map { HeadphoneProfile(name: $0, symbol: "briefcase.fill", noiseMode: .noiseCancelling) }
    }

    private func chip(_ profile: HeadphoneProfile) -> CGSize {
        NSHostingController(rootView: ProfileChip(profile: profile, on: false)).sizeThatFits(in: CGSize(width: 2000, height: 1000))
    }

    private func menuRows(_ profiles: [HeadphoneProfile]) -> CGSize {
        NSHostingController(rootView: ProfileChipRows(profiles: profiles, activeID: nil) { _ in }.frame(width: menuRow))
            .sizeThatFits(in: CGSize(width: menuRow, height: 2000))
    }

    /// In Spanish the fourth default profile was outside the menu, and nothing showed that it was there.
    func testTheMenuShowsEveryDefaultProfileInEveryLanguage() throws {
        var wrapped: [String] = []
        for language in ["tr", "en", "de", "fr", "es", "it", "ja", "zh-Hans"] {
            let texts = try table(language)
            let names = try ["Ofis", "Yolda", "Odak", "Görüşme"].map { language == "tr" ? texts[$0] ?? $0 : try XCTUnwrap(texts[$0], $0) }
            let all = profiles(names)
            let chips = all.map(chip)
            for (name, size) in zip(names, chips) { XCTAssertLessThanOrEqual(size.width, menuRow, "\(language): \(name)") }
            let line = try XCTUnwrap(chips.map(\.height).max())
            // Rows filled from the left, as many chips in each as fit.
            var rows = 1, used: CGFloat = 0
            for size in chips {
                if used > 0, used + 6 + size.width > menuRow { rows += 1; used = size.width } else { used += (used > 0 ? 6 : 0) + size.width }
            }
            XCTAssertEqual(menuRows(all).height, CGFloat(rows) * line + CGFloat(rows - 1) * 6, accuracy: 0.5, language)
            if rows > 1 { wrapped.append(language) }
        }
        XCTAssertEqual(Set(wrapped).intersection(["es", "fr"]), ["es", "fr"], "These two need a second row")
    }

    func testALongProfileNameIsShortenedToTheMenuWidth() {
        let long = profiles([String(repeating: "Benim uzun profil adım ", count: 6)])
        XCTAssertGreaterThan(chip(long[0]).width, menuRow)
        XCTAssertEqual(menuRows(long).height, chip(long[0]).height, accuracy: 0.5, "One line, not several")
        let chips = NSHostingController(rootView: FlowLayout(spacing: 6) { ProfileChip(profile: long[0], on: false) })
        XCTAssertLessThanOrEqual(chips.sizeThatFits(in: CGSize(width: menuRow, height: 1000)).width, menuRow)
    }

    func testManyProfilesDoNotMakeTheMenuTallerThanTheScreen() {
        XCTAssertEqual(menuRows(profiles((1...60).map { "Profil \($0)" })).height, ProfileChipRows.maxHeight, accuracy: 0.5)
    }
}
