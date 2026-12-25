import Carbon.HIToolbox
import XCTest

/// 1.4: shortcut conflicts, the noise-mode cycle, DSEE / Speak-to-Chat from the keyboard and the
/// rating request after automatic switches.
@MainActor
final class HotKeyConflictTests: XCTestCase {
    private func combo(_ code: Int, _ mods: Int) -> HotKeyCombo {
        HotKeyCombo(keyCode: UInt32(code), modifiers: UInt32(mods), key: "?")
    }

    private func check(_ c: HotKeyCombo, for action: HotKeyAction = .cycleMode,
                       existing: [HotKeyAction: HotKeyCombo] = [:], system: [HotKeyCombo] = []) -> HotKeyConflict? {
        HotKeyConflict.check(c, for: action, existing: existing, enabledSystem: system)
    }

    func testDefaultComboIsFreeOfSystemShortcuts() {
        XCTAssertNil(check(.default))
        XCTAssertFalse(HotKeyConflict.systemDefaults.contains {
            UInt32($0.code) == HotKeyCombo.default.keyCode && UInt32($0.mods) == HotKeyCombo.default.modifiers
        })
        // And with the shortcuts switched on on this Mac right now.
        XCTAssertNil(check(.default, system: HotKeyConflict.enabledSymbolicHotKeys()))
    }

    func testKnownMacOSShortcutsAreRefused() {
        XCTAssertEqual(check(combo(kVK_Space, cmdKey)), .system("Spotlight"))
        XCTAssertEqual(check(combo(kVK_ANSI_4, cmdKey | shiftKey)), .system(L("Ekran görüntüsü")))
        XCTAssertEqual(check(combo(kVK_ANSI_Q, cmdKey | controlKey)), .system(L("Ekranı Kilitle")))
        XCTAssertEqual(check(combo(kVK_Escape, cmdKey | optionKey)), .system(L("Çıkmaya Zorla")))
        XCTAssertEqual(check(combo(kVK_Space, controlKey)), .system(L("Giriş kaynağı")))
    }

    func testShortcutEnabledInSystemSettingsIsRefused() {
        let custom = combo(kVK_ANSI_K, controlKey | optionKey | cmdKey)
        XCTAssertNil(check(custom))
        XCTAssertEqual(check(custom, system: [custom]), .system(L("Sistem Ayarları kısayolu")))
    }

    func testEverydayAppShortcutsAndTypedCharactersAreRefused() {
        XCTAssertEqual(check(combo(kVK_ANSI_C, cmdKey)), .tooSimple)            // copy
        XCTAssertEqual(check(combo(kVK_ANSI_Z, cmdKey | shiftKey)), .tooSimple) // redo
        XCTAssertEqual(check(combo(kVK_ANSI_A, optionKey)), .tooSimple)         // types "å"
        XCTAssertEqual(check(combo(kVK_ANSI_E, controlKey)), .tooSimple)        // end of line
        XCTAssertNil(check(combo(kVK_F6, controlKey)))                          // an F key is fine
        XCTAssertNil(check(combo(kVK_ANSI_M, controlKey | optionKey)))
    }

    func testComboOfAnotherActionIsRefusedButItsOwnIsNot() {
        let existing: [HotKeyAction: HotKeyCombo] = [.cycleMode: .default]
        XCTAssertEqual(check(.default, for: .toggleDsee, existing: existing), .otherAction(.cycleMode))
        XCTAssertNil(check(.default, for: .cycleMode, existing: existing))
    }

    func testRefusedComboIsNotSavedAndExplainsWhy() {
        let session = SonySession()
        let hp = session.controller
        let before = hp.hotkeys[.nextEq]
        XCTAssertEqual(hp.setHotkey(combo(kVK_ANSI_C, cmdKey), for: .nextEq), .tooSimple)
        XCTAssertEqual(hp.hotkeys[.nextEq], before)
        XCTAssertEqual(hp.hotkeyErrors[.nextEq], HotKeyConflict.tooSimple.message)
    }
}

@MainActor
final class HotKeyActionTests: XCTestCase {
    func testCycleOrders() {
        XCTAssertEqual(HotKeyCycle.all.next(after: .noiseCancelling), .ambient)
        XCTAssertEqual(HotKeyCycle.all.next(after: .ambient), .off)
        XCTAssertEqual(HotKeyCycle.all.next(after: .off), .noiseCancelling)
        XCTAssertEqual(HotKeyCycle.ncAmbient.next(after: .noiseCancelling), .ambient)
        XCTAssertEqual(HotKeyCycle.ncAmbient.next(after: .ambient), .noiseCancelling)
        XCTAssertEqual(HotKeyCycle.ncAmbient.next(after: .off), .noiseCancelling)
        XCTAssertEqual(HotKeyCycle.ncOff.next(after: .noiseCancelling), .off)
        XCTAssertEqual(HotKeyCycle.ambientOff.next(after: .noiseCancelling), .ambient)
        XCTAssertEqual(HotKeyCycle.ambientOff.next(after: .off), .ambient)
        XCTAssertEqual(HotKeyCycle.all.next(after: nil), .noiseCancelling)
    }

    func testCycleShortcutFollowsTheChosenOrder() {
        let session = SonySession()
        let hp = session.controller
        let saved = hp.hotkeyCycle
        defer { hp.hotkeyCycle = saved }
        session.connect()
        hp.noiseMode = .noiseCancelling
        hp.hotkeyCycle = .ncOff
        hp.performHotKey(.cycleMode)
        XCTAssertEqual(hp.noiseMode, .off)
        hp.performHotKey(.cycleMode)
        XCTAssertEqual(hp.noiseMode, .noiseCancelling)
    }

    func testDseeShortcutTogglesWithTheSpecWrite() {
        let session = SonySession()
        let hp = session.controller
        session.connect()
        hp.buildChannel = .testFlight
        hp.dsee = true
        session.clear()
        hp.performHotKey(.toggleDsee)
        XCTAssertEqual(hp.dsee, false)
        XCTAssertEqual(session.payloads, [[0xe8, 0x01, 0x00]])
    }

    func testSpeakToChatShortcutTogglesWithTheSpecWrite() {
        let session = SonySession()
        let hp = session.controller
        session.connect()
        hp.speakToChat = false
        session.clear()
        hp.performHotKey(.toggleSpeakToChat)
        XCTAssertEqual(hp.speakToChat, true)
        XCTAssertEqual(session.payloads, [[0xf8, 0x0c, 0x00, 0x01]])
    }

    func testTogglesDoNothingWhenTheHeadphonesDoNotReportTheFeature() {
        let session = SonySession()
        let hp = session.controller
        session.connect()
        hp.buildChannel = .testFlight
        hp.dsee = nil
        hp.speakToChat = nil
        session.clear()
        hp.performHotKey(.toggleDsee)
        hp.performHotKey(.toggleSpeakToChat)
        XCTAssertTrue(session.payloads.isEmpty)
    }
}

@MainActor
final class ReviewPromptTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suite = ""
    private var clock = Date(timeIntervalSince1970: 1_000_000)
    private var requests = 0

    override func setUp() {
        suite = "ReviewPromptTests.\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suite)
        requests = 0
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suite)
    }

    private func prompt(version: String = "1.4") -> ReviewPrompt {
        ReviewPrompt(defaults: defaults, version: version, now: { [unowned self] in self.clock },
                     request: { [unowned self] in self.requests += 1 })
    }

    private func autoSwitch(_ p: ReviewPrompt, after seconds: TimeInterval = 5) {
        p.autoSwitchStarted()
        clock += seconds
        p.switchLanded()
    }

    private func ask(_ p: ReviewPrompt, connected: Bool = true) -> Bool {
        p.requestIfEligible(isDemo: false, connected: connected)
    }

    func testAsksOnlyAfterTheFifthSuccessfulAutomaticSwitch() {
        let p = prompt()
        for _ in 0..<4 { autoSwitch(p) }
        XCTAssertFalse(ask(p))
        XCTAssertEqual(requests, 0)
        autoSwitch(p)
        XCTAssertEqual(p.successfulSwitches, 5)
        XCTAssertTrue(ask(p))
        XCTAssertEqual(requests, 1)
    }

    func testAsksAfterThreeDistinctDaysOfSuccessfulUse() {
        let p = prompt()
        p.successfulUse()
        clock += 60
        p.successfulUse()                                       // same day twice is one day
        clock += 86_400
        p.successfulUse()
        XCTAssertEqual(p.successfulDays, 2)
        XCTAssertFalse(ask(p))
        clock += 86_400
        p.successfulUse()
        XCTAssertEqual(p.successfulDays, 3)
        XCTAssertTrue(ask(p))
        XCTAssertEqual(requests, 1)
        XCTAssertEqual(prompt().successfulDays, 3)              // stored, survives a relaunch
    }

    func testALandedSwitchIsAlsoADayOfSuccessfulUse() {
        let p = prompt()
        autoSwitch(p)
        XCTAssertEqual(p.successfulDays, 1)
        p.autoSwitchStarted()
        clock += ReviewPrompt.landingWindow + 1
        p.switchLanded()                                        // late: neither a switch nor a day
        XCTAssertEqual(p.successfulSwitches, 1)
        XCTAssertEqual(p.successfulDays, 1)
    }

    func testNeverAsksRightAfterAProblemOrWhileNotConnected() {
        let p = prompt()
        for _ in 0..<5 { autoSwitch(p) }
        XCTAssertFalse(ask(p, connected: false))                // disconnected / connecting
        p.problemOccurred()                                     // disconnect or error
        XCTAssertFalse(ask(p))
        clock += ReviewPrompt.problemCooldown - 1
        XCTAssertFalse(ask(p))
        clock += 2
        XCTAssertTrue(ask(p))
        XCTAssertEqual(requests, 1)
    }

    func testManualConnectsAndLateOrRepeatedLandingsDoNotCount() {
        let p = prompt()
        p.switchLanded()                                        // manual connect, nothing pending
        autoSwitch(p, after: ReviewPrompt.landingWindow + 1)    // never landed in time
        p.autoSwitchStarted()
        p.switchLanded()
        p.switchLanded()                                        // same switch reported twice
        XCTAssertEqual(p.successfulSwitches, 1)
    }

    func testAtMostOncePerVersionAndNeverInDemo() {
        let p = prompt()
        for _ in 0..<5 { autoSwitch(p) }
        XCTAssertFalse(p.requestIfEligible(isDemo: true, connected: true))
        XCTAssertTrue(ask(p))
        autoSwitch(p)
        XCTAssertFalse(ask(p))
        XCTAssertEqual(requests, 1)

        let next = prompt(version: "1.5")                       // counts are kept across versions
        XCTAssertTrue(ask(next))
        XCTAssertEqual(requests, 2)
    }

    func testWriteReviewLinkOpensTheAppStorePage() {
        XCTAssertEqual(ReviewPrompt.writeReviewURL.absoluteString,
                       "macappstore://apps.apple.com/app/id6833635897?action=write-review")
    }
}

extension ReviewPromptTests {
    func testPendingOnlyBetweenStartAndLanding() {
        let p = prompt()
        XCTAssertFalse(p.isPending)
        p.autoSwitchStarted()
        XCTAssertTrue(p.isPending)
        p.switchLanded()
        XCTAssertFalse(p.isPending)
    }
}

extension ReviewPromptTests {
    private func history() -> AutoSwitchHistory { AutoSwitchHistory(defaults: defaults) }

    func testSelfTestHistoryKeepsDurationAndOutcomeOfAutomaticSwitches() {
        let p = prompt()
        autoSwitch(p, after: 3)
        autoSwitch(p, after: ReviewPrompt.landingWindow + 2)
        p.autoSwitchStarted(.handoff)
        clock += ReviewPrompt.landingWindow + 1                 // never landed
        let records = p.recentSwitches
        XCTAssertEqual(records.map(\.outcome), [.landed, .late, .noLanding])
        XCTAssertEqual(records.map(\.kind), [.macAudio, .macAudio, .handoff])
        XCTAssertEqual(records[0].seconds, 3)
        XCTAssertNil(records[2].seconds)
        XCTAssertEqual(history().records, records)              // stored, survives a relaunch
    }

    func testSelfTestHistoryKeepsOnlyTheLastTen() {
        let p = prompt()
        for i in 1...12 { autoSwitch(p, after: TimeInterval(i)) }
        XCTAssertEqual(p.recentSwitches.count, AutoSwitchHistory.limit)
        XCTAssertEqual(p.recentSwitches.first?.seconds, 3)
    }
}

/// 1.4: DSEE Extreme from the menu bar and the keyboard is TestFlight-only until it is verified on hardware.
@MainActor
final class BuildChannelTests: XCTestCase {
    func testReceiptAndEnvironmentTellTheChannelsApart() {
        let folder = URL(fileURLWithPath: "/Applications/Headphone Control.app/Contents/_MASReceipt")
        XCTAssertEqual(BuildChannel.fromReceipt(folder.appendingPathComponent("sandboxReceipt"), exists: { _ in true }), .testFlight)
        XCTAssertEqual(BuildChannel.fromReceipt(folder.appendingPathComponent("receipt"), exists: { _ in true }), .appStore)
        XCTAssertEqual(BuildChannel.fromReceipt(folder.appendingPathComponent("receipt"), exists: { _ in false }), .local)
        XCTAssertEqual(BuildChannel.fromReceipt(nil), .local)
        XCTAssertEqual(BuildChannel.from(.sandbox), .testFlight)
        XCTAssertEqual(BuildChannel.from(.production), .appStore)
        XCTAssertEqual(BuildChannel.from(.xcode), .local)
    }

    func testExperimentalFeaturesOnlyInTestFlight() {
        let suite = "BuildChannelTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        defaults.set(true, forKey: BuildChannel.localOverrideKey)
        XCTAssertTrue(BuildChannel.testFlight.showsExperimental(defaults: defaults))
        XCTAssertFalse(BuildChannel.appStore.showsExperimental(defaults: defaults))   // no override in the store
        XCTAssertTrue(BuildChannel.local.showsExperimental(defaults: defaults))
    }

    func testAppStoreBuildHidesTheDseeShortcutAndIgnoresIt() {
        let session = SonySession()
        let hp = session.controller
        session.connect()
        hp.dsee = true
        hp.buildChannel = .appStore
        XCTAssertFalse(hp.showsExperimental)
        XCTAssertFalse(hp.availableHotKeys.contains(.toggleDsee))
        XCTAssertEqual(hp.availableHotKeys.count, HotKeyAction.allCases.count - 1)
        session.clear()
        hp.performHotKey(.toggleDsee)
        XCTAssertEqual(hp.dsee, true)
        XCTAssertTrue(session.payloads.isEmpty)

        hp.buildChannel = .testFlight
        XCTAssertTrue(hp.availableHotKeys.contains(.toggleDsee))
        hp.performHotKey(.toggleDsee)
        XCTAssertEqual(hp.dsee, false)
        XCTAssertEqual(session.payloads, [[0xe8, 0x01, 0x00]])
    }

    func testDseeSwitchIsTestFlightOnlyInEveryWindow() {
        let session = SonySession()
        let hp = session.controller
        session.connect()
        hp.dsee = true
        hp.buildChannel = .appStore
        XCTAssertNil(hp.dseeControl)                    // main window and menu bar both read dseeControl
        hp.buildChannel = .testFlight
        XCTAssertEqual(hp.dseeControl, true)
        hp.dsee = false
        XCTAssertEqual(hp.dseeControl, false)
        hp.dsee = nil
        XCTAssertNil(hp.dseeControl)                    // model without DSEE: no switch in TestFlight either
    }

    func testSelfTestDoesNotRunInTheAppStoreBuild() {
        let session = SonySession()
        let hp = session.controller
        session.connect()
        hp.buildChannel = .appStore
        hp.runHardwareSelfTest()
        XCTAssertFalse(hp.selfTestRunning)
    }
}
