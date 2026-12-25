import XCTest

/// Settings saved by the 1.7 (17) App Store version, written with its own code on 24.12.2026, must
/// open unchanged in 1.8.
@MainActor
final class MigrationTests: XCTestCase {
    private func decode<T: Decodable>(_: T.Type, _ json: String) throws -> T {
        try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }

    func testProfilesAndRulesFrom17() throws {
        let profiles = try decode([HeadphoneProfile].self, #"""
        [{"ambientLevel":12,"name":"On the go","symbol":"figure.walk","focusOnVoice":false,"speakToChat":false,"id":"45BADBC1-5491-4973-95DD-14B8E462492F","noiseMode":"ambient"},
         {"eqSteps":[1,2,3,4,5,6],"ambientLevel":7,"focusOnVoice":true,"eqPreset":161,"speakToChat":false,"symbol":"briefcase.fill","id":"780B3E1C-1BE1-46A4-8D3B-DC0FE0E6A53A","name":"Benim ofisim ğüş","noiseMode":"ambient"}]
        """#)
        XCTAssertEqual(profiles.map(\.name), ["On the go", "Benim ofisim ğüş"])
        let mine = try XCTUnwrap(profiles.last)
        XCTAssertEqual(mine.noiseMode, .ambient)
        XCTAssertEqual(mine.ambientLevel, 7)
        XCTAssertEqual(mine.focusOnVoice, true)
        XCTAssertEqual(mine.eqPreset, 0xa1)
        XCTAssertEqual(mine.eqSteps, [1, 2, 3, 4, 5, 6])
        XCTAssertEqual(mine.speakToChat, false)
        XCTAssertEqual(HeadphoneProfile.relocalized(mine).name, "Benim ofisim ğüş")

        let rules = try decode([AutomationRule].self, #"""
        [{"id":"E1A38396-5A52-48DB-BE1A-F8BFD8FA7D6D","trigger":{"call":{}},"profileID":"780B3E1C-1BE1-46A4-8D3B-DC0FE0E6A53A","enabled":true},
         {"id":"7EAB55C0-6046-4D06-B15B-BCEF7746FBBA","trigger":{"appRunning":{"bundleID":"a.b","name":"Zoom"}},"profileID":"45BADBC1-5491-4973-95DD-14B8E462492F","enabled":false},
         {"id":"1A342DE0-6CCA-40A7-BE90-33CECA20DA3F","trigger":{"screenLocked":{}},"profileID":"45BADBC1-5491-4973-95DD-14B8E462492F","enabled":true}]
        """#)
        XCTAssertEqual(rules.map(\.trigger), [.call, .appRunning(bundleID: "a.b", name: "Zoom"), .screenLocked])
        XCTAssertEqual(rules.map(\.enabled), [true, false, true])
        XCTAssertEqual(rules.first?.profileID, mine.id)
    }

    func testDeviceSettingsAndHistoryFrom17() throws {
        let devices = try decode([String: DeviceSettings].self, #"""
        {"AA:BB:CC:DD:EE:01":{"chosenModelID":"bose-qc-45","useMacMicrophone":true,"welcomed":true,"rememberVolume":false,"modelID":"bose-qc-ultra","nickname":"Spor kulaklığım","autoPull":false,"connectSamples":[3.5,4],"volume":42,"brandID":"bose","name":"Bose QC"}}
        """#)
        let s = try XCTUnwrap(devices["AA:BB:CC:DD:EE:01"])
        XCTAssertEqual(s.nickname, "Spor kulaklığım")
        XCTAssertEqual(s.autoPull, false)
        XCTAssertEqual(s.connectSamples, [3.5, 4])
        XCTAssertEqual(s.volume, 42)
        XCTAssertFalse(s.rememberVolume)
        XCTAssertTrue(s.useMacMicrophone && s.welcomed)
        XCTAssertEqual(s.chosenModelID, "bose-qc-45")

        let samples = try decode([BatteryHistory.Sample].self, #"[{"level":79,"charging":false,"t":819791285.468656},{"level":81,"charging":true,"t":819791285.46885}]"#)
        XCTAssertEqual(samples.map(\.level), [79, 81])
        let days = try decode([ListeningStats.Day].self, #"[{"id":"2026-12-24","playing":600,"volumeSeconds":24000,"connected":600}]"#)
        XCTAssertEqual(days.first?.playing, 600)
    }

    /// The names under which 1.7 stored its settings: renaming one silently resets it for everybody.
    func testStorageNamesAreTheOnesOf17() {
        XCTAssertEqual(HotKeyAction.allCases.map(\.defaultsPrefix), ["hotkey", "hotkey.2.", "hotkey.3.", "hotkey.4.", "hotkey.5.", "hotkey.6."])
        XCTAssertEqual(HotKeyCycle.allCases.map(\.rawValue), ["all", "ncAmbient", "ncOff", "ambientOff"])
        XCTAssertEqual(AppAppearance.allCases.map(\.rawValue), ["system", "light", "dark"])
        XCTAssertEqual(ListeningMode.allCases.map(\.rawValue), ["noiseCancelling", "ambient", "off"])
        XCTAssertEqual(DeviceSettingsStore.defaultsKey, "deviceSettings")
        XCTAssertEqual(ExperimentalAdapters.defaultsKey, "experimentalAdapters")
        XCTAssertEqual(MacHandoff.defaultsKey, "macHandoff")
    }
}
