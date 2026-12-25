import AppKit
import SwiftUI
import XCTest

/// 1.8 (33): small things that left a screen or the shortcuts in a wrong state.
@MainActor
final class WindowBehaviorTests: XCTestCase {
    private let combo = HotKeyCombo(keyCode: 45, modifiers: 4096, key: "N")

    // MARK: Recording a shortcut

    func testStartingAnotherRecorderEndsTheFirst() {
        let r = HotKeyRecording()
        let a = UUID(), b = UUID()
        var suspended: [Bool] = [], first = 0, second = 0
        r.start(a, suspend: { suspended.append($0) }, capture: { _ in first += 1; return true })
        r.start(b, suspend: { suspended.append($0) }, capture: { _ in second += 1; return true })
        XCTAssertEqual(r.owner, b)
        r.pressed(keyCode: 45, combo: combo)
        XCTAssertEqual([first, second], [0, 1], "only the recorder clicked last gets the keys")
        XCTAssertNil(r.owner, "nothing keeps swallowing key presses")
        XCTAssertEqual(suspended, [true, false, true, false])
    }

    func testLeavingTheWindowTurnsTheShortcutsOnAgain() {
        let r = HotKeyRecording()
        var suspended: [Bool] = []
        r.start(UUID(), suspend: { suspended.append($0) }, capture: { _ in true })
        NotificationCenter.default.post(name: NSWindow.didResignKeyNotification, object: nil)
        XCTAssertNil(r.owner)
        XCTAssertEqual(suspended, [true, false])
    }

    func testEscapeEndsAndATakenCombinationKeepsRecording() {
        let r = HotKeyRecording()
        let id = UUID()
        var suspended: [Bool] = []
        r.start(id, suspend: { suspended.append($0) }, capture: { _ in false })
        r.pressed(keyCode: 45, combo: combo)
        XCTAssertEqual(r.owner, id)
        XCTAssertEqual(suspended, [true, true], "storing turned them on: off again while recording")
        r.stop(UUID())
        XCTAssertEqual(r.owner, id, "another recorder going away does not end this one")
        r.pressed(keyCode: 53, combo: nil)
        XCTAssertNil(r.owner)
        XCTAssertEqual(suspended.last, false)
    }

    /// The x beside another shortcut, or a refused combination, registered all of them again.
    func testShortcutsStayOffWhileRecording() {
        HeadphoneController.previewMode = true
        let hp = HeadphoneController()
        hp.suspendHotKey(true)
        let before = hp.logLines.count
        XCTAssertNotNil(hp.setHotkey(HotKeyCombo(keyCode: 8, modifiers: 256, key: "C"), for: .nextEq), "⌘C is refused")
        XCTAssertEqual(hp.logLines.count, before, "each registered shortcut writes a line")
        XCTAssertNotNil(hp.hotkeyErrors[.nextEq])
    }

    // MARK: Tabs

    /// "Headphones" was open for a basic pair and then a Sony connected: Sound is shown, and marked as selected.
    func testAHiddenTabFallsBackToSound() {
        XCTAssertEqual(MainTab.shown(.device, for: .full), .sound)
        XCTAssertEqual(MainTab.shown(.device, for: .basic), .device)
        XCTAssertEqual(MainTab.shown(.profiles, for: .basic), .sound)
        XCTAssertEqual(MainTab.shown(.profiles, for: .full), .profiles)
        for caps in [HeadphoneCapabilities.full, .basic] {
            for tab in MainTab.allCases { XCTAssertTrue(MainTab.visible(for: caps).contains(MainTab.shown(tab, for: caps))) }
        }
    }

    // MARK: Profile editor

    /// Everything typed was lost when the headphones went out of range.
    func testTheProfileEditorSurvivesALostConnection() throws {
        HeadphoneController.previewMode = true
        let d = UserDefaults.standard, done = d.object(forKey: "onboardingDone")
        d.set(true, forKey: "onboardingDone")
        let hp = HeadphoneController(), store = ProfileStore.shared
        let window = NSWindow(contentRect: NSRect(x: -9000, y: -9000, width: 560, height: 820), styleMask: [.titled], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        defer {
            store.draft = nil
            RunLoop.main.run(until: Date().addingTimeInterval(0.5))
            window.orderOut(nil)
            window.contentView = nil
            if let done { d.set(done, forKey: "onboardingDone") } else { d.removeObject(forKey: "onboardingDone") }
        }
        hp.startDemo()
        hp.welcomeMatch = nil
        window.contentView = NSHostingView(rootView: MainView().environmentObject(hp).environmentObject(store))
        window.orderBack(nil)
        store.draft = ProfileDraft(profile: hp.captureProfile(), isNew: true)
        let end = Date().addingTimeInterval(5)
        while window.attachedSheet == nil, Date() < end { RunLoop.main.run(until: Date().addingTimeInterval(0.05)) }
        let sheet = try XCTUnwrap(window.attachedSheet)
        hp.state = .disconnected("x")
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        XCTAssertTrue(window.attachedSheet === sheet)
        XCTAssertNotNil(store.draft)
        hp.leaveDemo()
    }

    func testSavingAProfileReplacesOrAdds() {
        let store = ProfileStore.shared, saved = store.profiles
        defer { store.profiles = saved }
        var p = HeadphoneProfile(name: "A", symbol: "star")
        store.profiles = []
        store.save(p)
        p.name = "B"
        store.save(p)
        XCTAssertEqual(store.profiles.map(\.name), ["B"])
    }

    // MARK: Equalizer presets

    func testAProfilesPresetStaysInTheMenuWithOtherHeadphones() {
        let xm6 = EqualizerPreset.xm6Defaults
        XCTAssertEqual(EqualizerPreset.choices(xm6, including: 0x16), xm6 + [EqualizerPreset(number: 0x16)])
        XCTAssertEqual(EqualizerPreset.choices(xm6, including: 0x30), xm6)
        XCTAssertEqual(EqualizerPreset.choices(xm6, including: nil), xm6)
        XCTAssertEqual(EqualizerPreset.choices(xm6, including: 4000), xm6)
    }

    func testTheMarkOfAProfilesSettingStaysWithItsWord() {
        var p = HeadphoneProfile(name: "x", symbol: "star")
        p.speakToChat = true
        XCTAssertTrue(p.detail.hasSuffix("\u{00A0}✓"))
        p.speakToChat = false
        XCTAssertTrue(p.detail.hasSuffix("\u{00A0}✕"))
    }

    func testEditSwitchesToAPresetTheHeadphonesHave() {
        XCTAssertEqual(EqualizerPreset.editable(in: EqualizerPreset.xm5Defaults), .manual)
        XCTAssertEqual(EqualizerPreset.editable(in: [.off, EqualizerPreset(number: 0xa1)]).number, 0xa1)
        XCTAssertEqual(EqualizerPreset.editable(in: []), .manual)
    }
}
