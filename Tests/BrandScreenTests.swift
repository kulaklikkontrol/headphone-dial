import AppKit
import SwiftUI
import XCTest

/// 1.8 (31): what the brand screens show when the headphones or the language change.
@MainActor
final class BrandScreenTests: XCTestCase {
    private let addresses = ["0A:00:00:00:00:01", "0A:00:00:00:00:02"]

    override func setUp() async throws { HeadphoneController.previewMode = true }
    override func tearDown() async throws { addresses.forEach { DeviceSettingsStore.shared.forget($0) } }

    private func adapter(_ address: String, _ hp: HeadphoneController) -> GenericBluetoothAdapter {
        let device = FakeDevice()
        device.address = address
        let identity = DeviceIdentity(name: "Acme Buds", address: address, vendorID: nil, productID: nil,
                                      serviceUUIDs: [KnownService.audioSink], isAudio: true)
        return GenericBluetoothAdapter(device: device, identity: identity, host: hp, routing: FakeRouting(),
                                       battery: FakeBattery(), schedule: { _, _ in }, now: { Date() })
    }

    private func fields(_ view: NSView) -> [NSTextField] {
        (view as? NSTextField).map { $0.isEditable ? [$0] : [] } ?? view.subviews.flatMap(fields)
    }

    func testTheNicknameFieldFollowsTheHeadphones() async throws {
        let hp = HeadphoneController()
        let store = DeviceSettingsStore.shared
        store.update(addresses[0]) { $0.nickname = "Spor" }
        store.update(addresses[1]) { $0.nickname = "Ofis" }
        hp.use(adapter(addresses[0], hp))
        hp.state = .connected
        let host = NSHostingView(rootView: Form { DeviceSettingsSection() }.formStyle(.grouped).environmentObject(hp))
        host.frame = NSRect(x: 0, y: 0, width: 520, height: 700)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: true)
        window.isReleasedWhenClosed = false
        window.contentView = host
        func shown(_ expected: String) async -> [String] {
            for _ in 0..<40 {
                host.layoutSubtreeIfNeeded()
                if fields(host).map(\.stringValue) == [expected] { break }
                try? await Task.sleep(for: .milliseconds(25))
            }
            return fields(host).map(\.stringValue)
        }
        let first = await shown("Spor")
        XCTAssertEqual(first, ["Spor"])
        hp.use(adapter(addresses[1], hp))       // both are connected: the tab stays open
        let second = await shown("Ofis")
        XCTAssertEqual(second, ["Ofis"])
        XCTAssertEqual(store[addresses[0]].nickname, "Spor")
        XCTAssertEqual(store[addresses[1]].nickname, "Ofis", "the other pair's name was not written over this one")
    }

    /// The catalog's notes are English research notes ("so the value `exists` is false"): never on screen.
    func testBrandsWithAClosedProtocolSayItInTheAppsLanguage() throws {
        for id in ["apple", "beats", "jabra", "soundcore"] {
            XCTAssertEqual(BrandBehavior.closedProtocolNote(brandID: id), SupportBadge.planned.help, id)
        }
        for id in ["sony", "bose", "sennheiser", "nothing", "marshall"] {
            XCTAssertNil(BrandBehavior.closedProtocolNote(brandID: id), id)
        }
        let views = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Sources/BrandViews.swift")
        XCTAssertFalse(try String(contentsOf: views, encoding: .utf8).contains("openControlSpec"))
    }

    func testDecibelsAreWrittenAsInTheUsersLanguage() {
        XCTAssertEqual(SennheiserAdapter.dbLabel(-30, locale: Locale(identifier: "en_US")), "-3.0 dB")
        XCTAssertEqual(SennheiserAdapter.dbLabel(-30, locale: Locale(identifier: "de_DE")), "-3,0 dB")
        XCTAssertEqual(SennheiserAdapter.dbLabel(25, locale: Locale(identifier: "tr_TR")), "+2,5 dB")
    }

    /// The brand sections are in the App Store build too: their badge must not say "TestFlight build only".
    func testTheExperimentalBadgeSaysTestFlightOnlyWhereThatIsTrue() throws {
        XCTAssertEqual(ExperimentalBadge.helpText(testFlightOnly: false), SupportBadge.experimental.help)
        XCTAssertFalse(ExperimentalBadge.helpText(testFlightOnly: false).contains("TestFlight"))
        XCTAssertTrue(ExperimentalBadge.helpText(testFlightOnly: true).contains("TestFlight"))
        let sources = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Sources")
        // DSEE Extreme (three places) and the hardware self-test: hidden in the App Store build.
        XCTAssertFalse(try String(contentsOf: sources.appendingPathComponent("Views.swift"), encoding: .utf8).contains("ExperimentalBadge()"))
        for file in ["BrandViews", "SennheiserAdapter", "BoseAdapter", "FastPairAdapter", "CapturedAdapters", "DiagnosticsViews"] {
            let text = try String(contentsOf: sources.appendingPathComponent(file + ".swift"), encoding: .utf8)
            XCTAssertFalse(text.contains("ExperimentalBadge(testFlightOnly: true)"), file)
        }
    }

    func testOnlyTestersAreSentToTestFlightFeedback() {
        XCTAssertTrue(DiagnosticsReport.copiedMessage(.testFlight).contains("TestFlight"))
        XCTAssertFalse(DiagnosticsReport.copiedMessage(.appStore).contains("TestFlight"))
        XCTAssertFalse(DiagnosticsReport.copiedMessage(.local).contains("TestFlight"))
    }

    func testAProfileWithADamagedPresetNumberDoesNotCrash() {
        var p = HeadphoneProfile(name: "x", symbol: "star")
        p.eqPreset = 4000
        XCTAssertFalse(p.detail.isEmpty)
        p.eqPreset = -1
        XCTAssertFalse(p.detail.isEmpty)
    }
}
