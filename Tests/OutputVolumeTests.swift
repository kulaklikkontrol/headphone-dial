import CoreAudio
import ServiceManagement
import XCTest

/// The remembered volume may only come back when the sound has just moved to the headphones and nobody
/// has touched the volume since: anything else would make the music jump to an old, louder value.
@MainActor
final class OutputVolumeTests: XCTestCase {
    private let speakers: AudioObjectID = 1, headphones: AudioObjectID = 2
    private var now = Date(timeIntervalSince1970: 1_000_000)
    private var output: AudioObjectID?
    private var outputChanged: (@MainActor () -> Void)?
    private var volumeListeners: [AudioObjectID: @MainActor () -> Void] = [:]
    private var changes = 0

    private func monitor(startingOn device: AudioObjectID?) -> OutputVolumeMonitor {
        output = device
        let source = OutputVolumeMonitor.Source(
            output: { [unowned self] in output },
            observeOutput: { [unowned self] change in outputChanged = change; return {} },
            observeVolume: { [unowned self] device, change in
                volumeListeners[device] = change
                return { [unowned self] in volumeListeners[device] = nil }
            })
        return OutputVolumeMonitor(source: source, now: { [unowned self] in now }, changed: { [unowned self] in changes += 1 })
    }
    private func move(to device: AudioObjectID) { output = device; outputChanged?() }
    private func mayRestore(_ m: OutputVolumeMonitor) -> Bool { m.history.mayRestore(on: headphones, now: now) }

    func testSoundThatHasJustArrivedMayGetItsVolumeBack() {
        let m = monitor(startingOn: speakers)
        XCTAssertTrue(mayRestore(m), "not routed yet: the restore waits for it")
        move(to: headphones)
        now += 1
        volumeListeners[headphones]?()          // macOS sets the volume of the new output itself
        now += 4
        XCTAssertTrue(mayRestore(m))
    }

    /// Quit at 60%, turned down to 20% with the keyboard, app opened again: it must stay at 20%.
    func testSoundThatWasThereBeforeTheAppKeepsItsVolume() {
        XCTAssertFalse(mayRestore(monitor(startingOn: headphones)))
    }

    /// Sony: 2.5 s and the handshake pass between the sound moving and "connected".
    func testVolumeChangedWhileTheAppWasConnectingWins() {
        let m = monitor(startingOn: speakers)
        move(to: headphones)
        now += 3
        volumeListeners[headphones]?()
        now += 1
        XCTAssertFalse(mayRestore(m))
    }

    func testReopenedControlChannelDoesNotRestore() {
        let m = monitor(startingOn: speakers)
        move(to: headphones)
        now += OutputVolumeHistory.fresh + 1
        XCTAssertFalse(mayRestore(m))
        move(to: speakers)
        move(to: headphones)
        XCTAssertTrue(mayRestore(m), "a new arrival")
    }

    /// The slider followed the keyboard only once a minute.
    func testKeyboardAndOutputChangesAreReported() {
        let m = monitor(startingOn: speakers)
        volumeListeners[speakers]?()
        XCTAssertEqual(changes, 1)
        move(to: headphones)
        XCTAssertEqual(changes, 2)
        XCTAssertNil(volumeListeners[speakers], "the old output is not followed any more")
        volumeListeners[headphones]?()
        XCTAssertEqual(changes, 3)
        outputChanged?()                        // same output again
        XCTAssertEqual(changes, 3)
        withExtendedLifetime(m) {}
    }

    /// macOS gives a new output its own volume; that is no reason to give up the remembered one.
    func testMacOSsOwnFirstVolumeDoesNotCancelTheRestore() {
        var history = OutputVolumeHistory(output: speakers)
        history.moved(to: headphones, at: now)
        history.volumeChanged(at: now.addingTimeInterval(0.3))
        func changed(_ history: OutputVolumeHistory?, on devices: Set<AudioObjectID>) -> Bool {
            VolumeRestore.changedByUser(target: headphones, arrival: history, now: now.addingTimeInterval(3)) { ignored in
                devices.contains { $0 != ignored }
            }
        }
        XCTAssertFalse(changed(history, on: [headphones]))
        XCTAssertTrue(changed(history, on: [speakers]), "turned down before the sound moved")
        XCTAssertTrue(changed(nil, on: [headphones]), "nothing known about the arrival: any change counts")
        history.volumeChanged(at: now.addingTimeInterval(2.5))
        XCTAssertTrue(changed(history, on: [headphones]))
    }

    // MARK: Small states shown wrongly

    func testLoginSwitchFollowsSystemSettings() {
        XCTAssertTrue(LoginItem.shown(.enabled, message: LoginItem.approvalMessage).on)
        XCTAssertNil(LoginItem.shown(.enabled, message: LoginItem.approvalMessage).message)
        XCTAssertTrue(LoginItem.shown(.requiresApproval, message: nil).on)
        XCTAssertEqual(LoginItem.shown(.requiresApproval, message: nil).message, LoginItem.approvalMessage)
        XCTAssertFalse(LoginItem.shown(.notRegistered, message: LoginItem.approvalMessage).on)
        XCTAssertNil(LoginItem.shown(.notRegistered, message: LoginItem.approvalMessage).message)
        XCTAssertEqual(LoginItem.shown(.notRegistered, message: "error").message, "error")
    }

    func testKeysWithoutACharacterHaveAReadableName() {
        XCTAssertEqual(HotKeyCombo.label(keyCode: 105, characters: "\u{F710}"), "F13")
        XCTAssertEqual(HotKeyCombo.label(keyCode: 115, characters: "\u{F729}"), "↖")
        XCTAssertEqual(HotKeyCombo.label(keyCode: 200, characters: "\u{F7FF}"), "#200")
        XCTAssertEqual(HotKeyCombo.label(keyCode: 45, characters: "n"), "N")
        XCTAssertEqual(HotKeyCombo.label(keyCode: 45, characters: "N"), "N", "a saved name stays")
    }

    func testTimeLeftInTheWidgetIsNeverZero() {
        var s = WidgetSnapshot()
        XCTAssertNil(s.hoursLeftText)
        func text(_ hours: Double) -> String { s.hoursLeft = hours; return s.hoursLeftText ?? "" }
        XCTAssertTrue(text(21.4).contains("21"))
        XCTAssertTrue(text(0.6).contains("1"))
        XCTAssertTrue(text(0.4).contains("25"))
        XCTAssertTrue(text(0.01).contains("5"))
    }

    func testTheProfileEditorSavesWhatItShows() {
        var p = HeadphoneProfile(name: "x", symbol: "star", noiseMode: .noiseCancelling)
        p.fillAmbientValues()
        XCTAssertNil(p.ambientLevel, "nothing is shown for noise cancelling")
        p.noiseMode = .ambient
        p.fillAmbientValues()
        XCTAssertEqual(p.ambientLevel, 10)
        XCTAssertEqual(p.focusOnVoice, false)
        p.ambientLevel = 17; p.focusOnVoice = true
        p.fillAmbientValues()
        XCTAssertEqual(p.ambientLevel, 17)
        XCTAssertEqual(p.focusOnVoice, true)
    }
}
