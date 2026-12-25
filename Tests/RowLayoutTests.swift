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
}
