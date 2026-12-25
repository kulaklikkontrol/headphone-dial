import XCTest

final class WidgetSnapshotTests: XCTestCase {
    /// Connected headphones whose mode is not known yet were shown as "not connected" on the widget's mode button.
    func testUnknownModeIsNotShownAsDisconnected() {
        var s = WidgetSnapshot()
        XCTAssertNil(s.shownMode)
        s.connected = true
        XCTAssertEqual(s.shownMode, WidgetSnapshot.unknownMode)
        s.mode = "ambient"
        XCTAssertEqual(s.shownMode, "ambient")
        s.connected = false
        XCTAssertNil(s.shownMode, "a mode left over from the last connection is not shown")
    }

    // MARK: After a crash

    private func lockFile() -> URL {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("app-\(UUID().uuidString).lock")
        addTeardownBlock { try? FileManager.default.removeItem(at: file) }
        return file
    }

    private var running: WidgetSnapshot {
        var s = WidgetSnapshot()
        s.appRunning = true; s.connected = true; s.lockHeld = true; s.deviceName = "Acme"; s.battery = 50
        return s
    }

    func testTheLockSaysWhetherTheAppRuns() {
        let file = lockFile()
        XCTAssertFalse(AppLock.isHeld(file), "never started")
        let app = AppLock(file: file)
        XCTAssertTrue(app.hold())
        XCTAssertTrue(app.hold())
        XCTAssertTrue(AppLock.isHeld(file))
        XCTAssertTrue(AppLock.isHeld(file), "looking does not take it away")
        app.release()
        XCTAssertFalse(AppLock.isHeld(file))
        XCTAssertFalse(AppLock(file: nil).hold())
    }

    /// A real process that is killed, as in a crash: nothing runs any more that could correct the snapshot.
    func testAKilledAppIsNotShownAsRunning() throws {
        let file = lockFile()
        let app = Process(), out = Pipe()
        app.executableURL = URL(fileURLWithPath: "/usr/bin/perl")
        app.arguments = ["-e", "use Fcntl ':flock'; open(F, '>', $ARGV[0]) or die; flock(F, LOCK_EX) or die; $| = 1; print 'held'; sleep 60", file.path]
        app.standardOutput = out
        try app.run()
        XCTAssertEqual(String(data: out.fileHandleForReading.readData(ofLength: 4), encoding: .utf8), "held")
        XCTAssertEqual(running.checked(appIsRunning: AppLock.isHeld(file)), running)

        kill(app.processIdentifier, SIGKILL)
        app.waitUntilExit()
        let after = running.checked(appIsRunning: AppLock.isHeld(file))
        XCTAssertFalse(after.appRunning)
        XCTAssertFalse(after.connected)
        XCTAssertNil(after.shownMode)
        XCTAssertThrowsError(try after.batteryLevel())
    }

    func testOnlySnapshotsWithALockAreDoubted() {
        var s = running
        s.lockHeld = false                                      // the app had no lock to hold: its word counts
        XCTAssertEqual(s.checked(appIsRunning: false), s)
        s.lockHeld = nil                                        // from before this version, that app is gone
        XCTAssertFalse(s.checked(appIsRunning: false).appRunning)
    }

    func testAWidgetThatShowsARunningAppLooksAgain() {
        let now = Date()
        XCTAssertEqual(running.nextCheck(after: now), now.addingTimeInterval(WidgetSnapshot.recheckInterval))
        XCTAssertNil(WidgetSnapshot().nextCheck(after: now))
    }

    /// The widget, the controls and their buttons use the checked snapshot.
    func testTheWidgetNeverShowsTheUncheckedSnapshot() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let widget = try String(contentsOf: root.appendingPathComponent("Widgets/HeadphoneWidgets.swift"), encoding: .utf8)
        XCTAssertFalse(widget.contains("WidgetSnapshot.load()"))
        XCTAssertTrue(widget.contains("nextCheck(after:"))
        let shared = try String(contentsOf: root.appendingPathComponent("Shared/SharedState.swift"), encoding: .utf8)
        XCTAssertTrue(shared.contains("guard WidgetSnapshot.current().appRunning"))
    }

    /// Long translations: one line, then smaller, then a second line; never a fixed single line.
    func testWidgetButtonsAndEarbudBatteriesMayUseASecondLine() throws {
        let root = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
        let source = try String(contentsOf: root.appendingPathComponent("Widgets/HeadphoneWidgets.swift"), encoding: .utf8)
        XCTAssertEqual(source.components(separatedBy: "ButtonLabel(title:").count - 1, 2)
        XCTAssertTrue(source.contains("ViewThatFits(in: .horizontal)"))
        XCTAssertTrue(source.contains("Text(verbatim: s.deviceName).font(.caption.weight(.semibold)).lineLimit(2)"))
    }
}
