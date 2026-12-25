import XCTest

/// Locks the automatic switching rules in `ProfileStore` (rule → profile, restore afterwards,
/// "move audio to this Mac") against the shared controller, with Bluetooth replaced by `SonySession`.
/// Saved profiles/rules are snapshotted and restored so a test run leaves no trace.
@MainActor
final class AutomationTests: XCTestCase {

    let macHost = "AA:BB:CC:DD:EE:01"
    let macPhone = "AA:BB:CC:DD:EE:02"

    var finderRunning: Bool {
        NSWorkspace.shared.runningApplications.contains { $0.bundleIdentifier == "com.apple.finder" }
    }

    /// Runs `body` with the shared store and a connected shared controller in a known state.
    func withAutomation(_ body: (SonySession, ProfileStore) throws -> Void) rethrows {
        HeadphoneController.previewMode = true
        let f = SonySession(HeadphoneController.shared)
        let store = ProfileStore.shared
        let d = AppGroup.defaults
        let savedData = (d.data(forKey: "profiles"), d.data(forKey: "rules"))
        let saved = (store.profiles, store.rules, store.automationEnabled, store.restoreAfterRule, store.autoPullAudio)

        let hp = f.controller
        hp.handle(.closed("test reset"))
        f.connect()
        hp.noiseMode = .noiseCancelling
        hp.ambientLevel = 5
        hp.focusOnVoice = false
        hp.eqPreset = EqualizerPreset(number: 0x10)
        hp.speakToChat = nil
        hp.pairedDevices = []
        hp.hostAddress = nil
        store.rules = []
        store.forgetRuleRecords()
        store.activeProfileID = nil
        store.automationEnabled = true
        store.restoreAfterRule = true
        store.autoPullAudio = false
        f.clear()

        defer {
            store.forgetRuleRecords()
            store.automationEnabled = false
            store.rules = saved.1
            store.profiles = saved.0
            store.automationEnabled = saved.2
            store.restoreAfterRule = saved.3
            store.autoPullAudio = saved.4
            store.activeProfileID = nil
            for (key, value) in [("profiles", savedData.0), ("rules", savedData.1)] {
                if let value { d.set(value, forKey: key) } else { d.removeObject(forKey: key) }
            }
            hp.handle(.closed("test end"))
            hp.link.writeOverride = nil
        }
        try body(f, store)
    }

    func profile(_ name: String, mode: ListeningMode, level: Int? = nil) -> HeadphoneProfile {
        var p = HeadphoneProfile(name: name, symbol: "star")
        p.noiseMode = mode
        p.ambientLevel = level
        return p
    }

    // MARK: Rules

    func testRuleAppliesProfileThenRestoresBaseline() throws {
        try XCTSkipUnless(finderRunning, "needs Finder as a running app")
        try withAutomation { f, store in
            let p = profile("Ofis", mode: .ambient, level: 8)
            store.profiles = [p]
            let rule = AutomationRule(trigger: .appRunning(bundleID: "com.apple.finder", name: "Finder"), profileID: p.id)

            XCTAssertEqual(f.sent { store.rules = [rule] }, [[0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x08]])
            XCTAssertEqual(store.activeRuleIDs, [rule.id])
            XCTAssertEqual(store.activeProfileID, p.id)
            XCTAssertEqual(f.controller.noiseMode, .ambient)

            // Re-evaluating with nothing changed sends nothing.
            XCTAssertEqual(f.sent { store.evaluateAll() }, [])

            // Rule ends → the settings from before the rule come back (NC, ambient level 5 + EQ preset 0x10).
            XCTAssertEqual(f.sent { store.rules = [] }, [
                [0x68, 0x17, 0x01, 0x01, 0x00, 0x00, 0x05],
                [0x58, 0x00, 0x10, 0x00], [0x56, 0x00],
            ])
            XCTAssertEqual(store.activeRuleIDs, [])
            XCTAssertNil(store.activeProfileID)
            XCTAssertEqual(f.controller.noiseMode, .noiseCancelling)
        }
    }

    /// "Call" turned the level down and voice focus on; both stayed after the call.
    func testARuleGivesTheAmbientLevelAndVoiceFocusBack() throws {
        try XCTSkipUnless(finderRunning, "needs Finder as a running app")
        try withAutomation { f, store in
            var call = profile("Görüşme", mode: .ambient, level: 10)
            call.focusOnVoice = true
            store.profiles = [call]
            f.controller.ambientLevel = 18
            store.rules = [AutomationRule(trigger: .appRunning(bundleID: "com.apple.finder", name: "Finder"), profileID: call.id)]
            XCTAssertEqual(f.controller.ambientLevel, 10)
            XCTAssertTrue(f.controller.focusOnVoice)
            f.drain()
            store.rules = []
            XCTAssertEqual(f.controller.noiseMode, .noiseCancelling)
            XCTAssertEqual(f.controller.ambientLevel, 18)
            XCTAssertFalse(f.controller.focusOnVoice)
            f.drain()
            XCTAssertEqual(f.sent { f.controller.setNoiseMode(.ambient) }, [[0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x12]])
        }
    }

    /// The shortcut works while the headphones are off; the profile was then shown as active, never sent.
    func testTheNextProfileShortcutDoesNothingWithoutAConnection() throws {
        try withAutomation { f, store in
            store.profiles = [profile("A", mode: .ambient, level: 3), profile("B", mode: .off)]
            f.controller.state = .disconnected("x")
            XCTAssertEqual(f.controller.controlLevel, .full)
            XCTAssertEqual(f.sent { store.applyNext() }, [])
            XCTAssertNil(store.activeProfileID)
            f.controller.state = .connected
            store.applyNext()
            XCTAssertEqual(store.activeProfileID, store.profiles[0].id)
        }
    }

    func testNewestRuleWinsAndInactiveRulesAreIgnored() throws {
        try XCTSkipUnless(finderRunning, "needs Finder as a running app")
        try withAutomation { f, store in
            let a = profile("A", mode: .ambient, level: 3)
            let b = profile("B", mode: .off)
            store.profiles = [a, b]
            let finder = RuleTrigger.appRunning(bundleID: "com.apple.finder", name: "Finder")
            let r1 = AutomationRule(trigger: finder, profileID: a.id)
            let r2 = AutomationRule(trigger: finder, profileID: b.id)
            var disabled = AutomationRule(trigger: finder, profileID: a.id)
            disabled.enabled = false
            let missing = AutomationRule(trigger: .appRunning(bundleID: "invalid.test.no-such-app", name: "Yok"), profileID: a.id)
            let locked = AutomationRule(trigger: .screenLocked, profileID: a.id)

            // Rules starting together: the last one in the list wins, only its profile is applied.
            XCTAssertEqual(f.sent { store.rules = [r1, missing, locked, r2, disabled] }, [[0x68, 0x17, 0x01, 0x00, 0x00, 0x00, 0x05]])
            XCTAssertEqual(store.activeRuleIDs, [r1.id, r2.id])
            XCTAssertEqual(store.activeProfileID, b.id)

            // The top rule goes away → the remaining active rule's profile takes over.
            XCTAssertEqual(f.sent { store.rules = [r1] }, [[0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x03]])
            XCTAssertEqual(store.activeRuleIDs, [r1.id])
            XCTAssertEqual(store.activeProfileID, a.id)
        }
    }

    func testAutomationOffAndNoRestore() throws {
        try XCTSkipUnless(finderRunning, "needs Finder as a running app")
        try withAutomation { f, store in
            let p = profile("Ofis", mode: .ambient, level: 8)
            store.profiles = [p]
            let rule = AutomationRule(trigger: .appRunning(bundleID: "com.apple.finder", name: "Finder"), profileID: p.id)

            store.automationEnabled = false
            XCTAssertEqual(f.sent { store.rules = [rule] }, [])
            XCTAssertEqual(store.activeRuleIDs, [])

            store.automationEnabled = true
            store.restoreAfterRule = false
            XCTAssertEqual(f.sent { store.evaluateAll() }, [[0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x08]])
            XCTAssertEqual(f.sent { store.rules = [] }, [], "restore disabled")
            XCTAssertEqual(store.activeProfileID, p.id)
            XCTAssertEqual(f.controller.noiseMode, .ambient)
        }
    }

    func testRulesDoNotSendWhileDisconnectedOrInDemo() throws {
        try XCTSkipUnless(finderRunning, "needs Finder as a running app")
        try withAutomation { f, store in
            let p = profile("Ofis", mode: .ambient, level: 8)
            store.profiles = [p]
            let rule = AutomationRule(trigger: .appRunning(bundleID: "com.apple.finder", name: "Finder"), profileID: p.id)

            f.controller.handle(.closed("gone"))
            XCTAssertEqual(f.sent { store.rules = [rule] }, [])
            XCTAssertEqual(store.activeRuleIDs, [rule.id], "rule state is still tracked")
            XCTAssertNil(store.activeProfileID)

            f.connect()
            store.rules = []
            f.controller.startDemo()
            XCTAssertEqual(f.sent { store.rules = [rule] }, [])
            XCTAssertNil(store.activeProfileID)
            f.controller.isDemo = false
        }
    }

    func testRuleThatStartedWithoutHeadphonesAppliesWhenTheyConnect() throws {
        try XCTSkipUnless(finderRunning, "needs Finder as a running app")
        try withAutomation { f, store in
            let p = profile("Ofis", mode: .ambient, level: 8)
            store.profiles = [p]
            f.controller.handle(.closed("gone"))
            store.rules = [AutomationRule(trigger: .appRunning(bundleID: "com.apple.finder", name: "Finder"), profileID: p.id)]

            f.connect()
            XCTAssertEqual(f.sent { store.applyActiveRule() }, [], "Settings not known yet: nothing could be restored later")
            f.device([0x67, 0x17, 0x01, 0x01, 0x00, 0x00, 0x05])
            XCTAssertEqual(f.sent { store.applyActiveRule() }, [[0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x08]])
            XCTAssertEqual(f.sent { store.applyActiveRule() }, [], "Once")
            XCTAssertEqual(f.sent { store.rules = [] }, [[0x68, 0x17, 0x01, 0x01, 0x00, 0x00, 0x05]], "Earlier mode and level restored")
        }
    }

    /// "While the screen is locked" ends on unlocking, when the Mac has just woken up and the headphones
    /// are still reconnecting: the profile of the rule used to stay on them.
    func testRuleThatEndedWithoutHeadphonesRestoresWhenTheyReturn() throws {
        try XCTSkipUnless(finderRunning, "needs Finder as a running app")
        try withAutomation { f, store in
            let p = profile("Ofis", mode: .off)
            store.profiles = [p]
            let rule = AutomationRule(trigger: .appRunning(bundleID: "com.apple.finder", name: "Finder"), profileID: p.id)
            f.controller.eqPreset = nil
            XCTAssertEqual(f.sent { store.rules = [rule] }.count, 1)
            f.controller.handle(.closed("sleep"))
            XCTAssertEqual(f.sent { store.rules = [] }, [])

            f.connect()
            f.device([0x67, 0x17, 0x01, 0x00, 0x00, 0x00, 0x05])
            XCTAssertEqual(f.sent { store.applyActiveRule() }, [[0x68, 0x17, 0x01, 0x01, 0x00, 0x00, 0x05]])
            XCTAssertEqual(f.controller.noiseMode, .noiseCancelling)
            XCTAssertEqual(f.sent { store.applyActiveRule() }, [])
        }
    }

    /// The link was already dead when the rule started or ended: the change never arrived.
    func testChangesLostWithTheConnectionAreSentAgain() throws {
        try XCTSkipUnless(finderRunning, "needs Finder as a running app")
        try withAutomation { f, store in
            let p = profile("Ofis", mode: .off)
            store.profiles = [p]
            f.controller.eqPreset = nil
            let rule = AutomationRule(trigger: .appRunning(bundleID: "com.apple.finder", name: "Finder"), profileID: p.id)
            let off: [UInt8] = [0x68, 0x17, 0x01, 0x00, 0x00, 0x00, 0x05]
            let cancelling: [UInt8] = [0x68, 0x17, 0x01, 0x01, 0x00, 0x00, 0x05]

            store.rules = [rule]                                    // no acknowledgement
            f.controller.handle(.closed("out of range"))
            f.connect()
            f.device([0x67, 0x17, 0x01, 0x01, 0x00, 0x00, 0x05])    // still noise cancelling
            XCTAssertEqual(f.sent { store.applyActiveRule() }, [off])
            XCTAssertEqual(f.sent { store.applyActiveRule() }, [], "arrived this time")

            store.rules = []
            f.controller.handle(.closed("out of range"))
            f.connect()
            f.device([0x67, 0x17, 0x01, 0x00, 0x00, 0x00, 0x05])    // still off
            XCTAssertEqual(f.sent { store.applyActiveRule() }, [cancelling], "the settings from before the rule, not the rule's own")
            XCTAssertEqual(f.sent { store.applyActiveRule() }, [])
        }
    }

    func testEachHeadphoneKeepsItsOwnEarlierSettings() throws {
        try XCTSkipUnless(finderRunning, "needs Finder as a running app")
        try withAutomation { f, store in
            @MainActor func use(_ address: String, reports payload: [UInt8]) {
                f.controller.handle(.closed("switch"))
                f.controller.prepareSony(identity: DeviceIdentity(name: "WH-1000XM5", address: address, isAudio: true))
                f.clear()
                f.controller.handle(.opened)
                f.acknowledge()
                f.device([0x01, 0x00, 0x03, 0x00, 0x20, 0x16, 0x00, 0x00])
                f.drain()
                f.device(payload)
            }
            let p = profile("Ofis", mode: .off)
            store.profiles = [p]
            use(macHost, reports: [0x67, 0x17, 0x01, 0x01, 0x00, 0x00, 0x05])          // noise cancelling
            _ = f.sent { store.rules = [AutomationRule(trigger: .appRunning(bundleID: "com.apple.finder", name: "Finder"), profileID: p.id)] }
            XCTAssertEqual(f.controller.noiseMode, .off)
            store.applyActiveRule()

            use(macPhone, reports: [0x67, 0x17, 0x01, 0x01, 0x01, 0x00, 0x09])         // ambient
            _ = f.sent { store.applyActiveRule() }
            XCTAssertEqual(f.controller.noiseMode, .off)
            _ = f.sent { store.rules = [] }
            XCTAssertEqual(f.controller.noiseMode, .ambient)

            use(macHost, reports: [0x67, 0x17, 0x01, 0x00, 0x00, 0x00, 0x05])          // still in the rule's profile
            _ = f.sent { store.applyActiveRule() }
            XCTAssertEqual(f.controller.noiseMode, .noiseCancelling)
        }
    }

    func testAnotherProfileForTheActiveRuleIsAppliedAtOnce() throws {
        try XCTSkipUnless(finderRunning, "needs Finder as a running app")
        try withAutomation { f, store in
            let a = profile("A", mode: .off), b = profile("B", mode: .ambient, level: 8)
            store.profiles = [a, b]
            f.controller.eqPreset = nil
            var rule = AutomationRule(trigger: .appRunning(bundleID: "com.apple.finder", name: "Finder"), profileID: a.id)
            _ = f.sent { store.rules = [rule] }
            rule.profileID = b.id
            XCTAssertEqual(f.sent { store.rules = [rule] }, [[0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x08]])
            XCTAssertEqual(f.sent { store.applyActiveRule() }, [])
            _ = f.sent { store.rules = [] }
            XCTAssertEqual(f.controller.noiseMode, .noiseCancelling, "from before the rule, not profile A")
        }
    }

    func testSettingsOfOneHeadphoneAreNotRestoredToAnother() throws {
        try XCTSkipUnless(finderRunning, "needs Finder as a running app")
        try withAutomation { f, store in
            let p = profile("Ofis", mode: .off)
            store.profiles = [p]
            let rule = AutomationRule(trigger: .appRunning(bundleID: "com.apple.finder", name: "Finder"), profileID: p.id)
            _ = f.sent { store.rules = [rule] }
            f.controller.handle(.closed("gone"))
            store.rules = []

            f.controller.prepareSony(identity: DeviceIdentity(name: "WH-1000XM5", address: "AA:BB:CC:DD:EE:77", isAudio: true))
            f.clear()
            f.controller.handle(.opened)
            f.acknowledge()
            f.device([0x01, 0x00, 0x03, 0x00, 0x20, 0x16, 0x00, 0x00])
            f.drain()
            f.device([0x67, 0x17, 0x01, 0x01, 0x01, 0x00, 0x05])
            XCTAssertEqual(f.sent { store.applyActiveRule() }, [])
            XCTAssertEqual(f.controller.noiseMode, .ambient)
        }
    }

    // MARK: Profiles from menu / Shortcuts

    func testApplyNextAndShortcutApplyProfile() async throws {
        try await withAutomationAsync { f, store in
            let a = profile("A", mode: .ambient, level: 4)
            let b = profile("B", mode: .off)
            store.profiles = [a, b]

            XCTAssertEqual(f.sent { store.applyNext() }, [[0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x04]])
            XCTAssertEqual(store.activeProfileID, a.id)
            XCTAssertEqual(f.sent { store.applyNext() }, [[0x68, 0x17, 0x01, 0x00, 0x00, 0x00, 0x04]])
            XCTAssertEqual(store.activeProfileID, b.id)
            XCTAssertEqual(f.sent { store.applyNext() }.first, [0x68, 0x17, 0x01, 0x01, 0x01, 0x00, 0x04], "wraps around")

            f.clear()
            try await f.controller.perform(.applyProfile(b.id))
            f.drain()
            XCTAssertEqual(f.payloads, [[0x68, 0x17, 0x01, 0x00, 0x00, 0x00, 0x04]])
            XCTAssertEqual(store.activeProfileID, b.id)

            do {
                try await f.controller.perform(.applyProfile(UUID()))
                XCTFail("unknown profile must throw")
            } catch let e as CommandError {
                XCTAssertEqual(e, .notFound)
            }
        }
    }

    /// Async twin of `withAutomation` (the body can call `perform`); automation itself stays off.
    func withAutomationAsync(_ body: (SonySession, ProfileStore) async throws -> Void) async throws {
        HeadphoneController.previewMode = true
        let f = SonySession(HeadphoneController.shared)
        let store = ProfileStore.shared
        let d = AppGroup.defaults
        let savedData = (d.data(forKey: "profiles"), d.data(forKey: "rules"))
        let saved = (store.profiles, store.rules, store.automationEnabled, store.restoreAfterRule, store.autoPullAudio)
        f.controller.handle(.closed("test reset"))
        f.connect()
        f.controller.noiseMode = .noiseCancelling
        f.controller.ambientLevel = 5
        f.controller.focusOnVoice = false
        f.controller.speakToChat = nil
        store.automationEnabled = false
        store.rules = []
        store.activeProfileID = nil
        f.clear()
        defer {
            store.rules = saved.1
            store.profiles = saved.0
            store.automationEnabled = saved.2
            store.restoreAfterRule = saved.3
            store.autoPullAudio = saved.4
            store.activeProfileID = nil
            for (key, value) in [("profiles", savedData.0), ("rules", savedData.1)] {
                if let value { d.set(value, forKey: key) } else { d.removeObject(forKey: key) }
            }
            f.controller.handle(.closed("test end"))
            f.controller.link.writeOverride = nil
        }
        try await body(f, store)
    }

    // MARK: Move audio to this Mac

    func pairedList(macPlaying: Bool, macConnected: Bool = true, phonePlaying: Bool) -> [UInt8] {
        // 0x37 type 02: count {mac status cod(3) len name} playbackIndex
        var p: [UInt8] = [0x37, 0x02, 0x02]
        p += Array(macHost.utf8) + [macConnected ? 0x01 : 0x00, 0x5A, 0x01, 0x0C, 0x03] + Array("Mac".utf8)
        p += Array(macPhone.utf8) + [0x02, 0x5A, 0x02, 0x0C, 0x06] + Array("iPhone".utf8)
        return p + [macPlaying ? 0x01 : phonePlaying ? 0x02 : 0x00]
    }

    /// All cases in one test: a successful pull starts a 15 s cool-down that outlives the test.
    func testPullAudioToMacRules() throws {
        try withAutomation { f, store in
            f.controller.hostAddress = macHost
            f.device(pairedList(macPlaying: false, phonePlaying: true), kind: .secondary)

            XCTAssertEqual(f.sent { store.pullAudioIfNeeded() }, [], "auto-pull is off")

            store.autoPullAudio = true
            f.device(pairedList(macPlaying: true, phonePlaying: false), kind: .secondary)
            XCTAssertEqual(f.sent { store.pullAudioIfNeeded() }, [], "already playing on the Mac")

            f.device(pairedList(macPlaying: false, phonePlaying: false), kind: .secondary)
            XCTAssertEqual(f.sent { store.pullAudioIfNeeded() }, [], "nothing plays on another device")

            f.device(pairedList(macPlaying: false, macConnected: false, phonePlaying: true), kind: .secondary)
            XCTAssertEqual(f.sent { store.pullAudioIfNeeded() }, [], "Mac not connected to the headphones")

            f.controller.hostAddress = "AA:BB:CC:DD:EE:99"
            f.device(pairedList(macPlaying: false, phonePlaying: true), kind: .secondary)
            XCTAssertEqual(f.sent { store.pullAudioIfNeeded() }, [], "this Mac is not in the list")

            f.controller.hostAddress = macHost
            XCTAssertEqual(f.sent { store.pullAudioIfNeeded() }, [[0x3C, 0x01] + Array(macHost.utf8)])
            XCTAssertEqual(f.commands.map(\.kind), [.secondary])

            f.device(pairedList(macPlaying: false, phonePlaying: true), kind: .secondary)
            XCTAssertEqual(f.sent { store.pullAudioIfNeeded() }, [], "15 s cool-down after a pull")
        }
    }
}
