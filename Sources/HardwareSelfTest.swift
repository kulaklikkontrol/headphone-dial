import AppKit
import Foundation

/// One automatic switch, kept for the hardware self-test report (no device names or addresses).
struct AutoSwitchRecord: Codable, Equatable {
    enum Kind: String, Codable { case macAudio, handoff }
    enum Outcome: String, Codable { case landed, late, noLanding }

    let date: Date
    let kind: Kind
    /// Seconds from the start of the switch until it landed; nil when it never did.
    let seconds: Double?
    let outcome: Outcome
}

/// The last few automatic switches, stored locally.
final class AutoSwitchHistory {
    static let limit = 10
    private static let key = "selfTest.autoSwitches"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) { self.defaults = defaults }

    var records: [AutoSwitchRecord] {
        guard let data = defaults.data(forKey: Self.key) else { return [] }
        return (try? JSONDecoder().decode([AutoSwitchRecord].self, from: data)) ?? []
    }

    func add(_ record: AutoSwitchRecord) {
        let kept = Array((records + [record]).suffix(Self.limit))
        defaults.set(try? JSONEncoder().encode(kept), forKey: Self.key)
    }
}

/// TestFlight-only check of the 1.4 shortcuts on real headphones: toggles DSEE Extreme twice
/// and steps once through the noise-mode cycle with the same calls the keyboard shortcuts use,
/// asks the headphone after every step what it now reports, and builds a short report for
/// TestFlight feedback. The report carries the model name from the catalog, never the
/// Bluetooth name or address.
@MainActor
final class HardwareSelfTest {
    enum Outcome: String {
        case ok = "OK"
        case mismatch = "MISMATCH"
        case noAnswer = "NO ANSWER"
    }

    struct Step: Equatable {
        let name: String
        let expected: String
        let sent: [UInt8]?
        let reported: String?
        let outcome: Outcome
        let milliseconds: Int
    }

    struct Report: Equatable {
        var header: [String]
        var steps: [Step]
        var switches: [AutoSwitchRecord]
        var note: String?

        var passed: Int { steps.filter { $0.outcome == .ok }.count }

        var text: String {
            var lines = header
            if let note { lines.append(note) }
            for (index, step) in steps.enumerated() {
                let sent = step.sent.map { $0.map { String(format: "%02x", $0) }.joined(separator: " ") } ?? "-"
                lines.append("\(index + 1). \(step.name): sent [\(sent)] expected \(step.expected), "
                             + "reported \(step.reported ?? "-") → \(step.outcome.rawValue) (\(step.milliseconds) ms)")
            }
            lines.append("Auto-switch (last \(switches.count)):")
            if switches.isEmpty { lines.append("- none yet") }
            let format = DateFormatter()
            format.locale = Locale(identifier: "en_US_POSIX")
            format.dateFormat = "yyyy-MM-dd HH:mm"
            for record in switches {
                let kind = record.kind == .handoff ? "Mac handoff" : "audio to Mac"
                let result: String
                switch record.outcome {
                case .landed: result = String(format: "landed in %.1f s", record.seconds ?? 0)
                case .late: result = String(format: "landed late, %.1f s", record.seconds ?? 0)
                case .noLanding: result = "did not land"
                }
                lines.append("- \(format.string(from: record.date)) \(kind): \(result)")
            }
            lines.append("Result: \(passed)/\(steps.count) OK")
            return lines.joined(separator: "\n")
        }
    }

    private let hp: HeadphoneController
    private let timeout: TimeInterval
    private let pollInterval: TimeInterval
    private let pause: @MainActor (TimeInterval) async -> Void
    private let switches: @MainActor () -> [AutoSwitchRecord]
    private let appVersion: String
    private var events: [SonyTapEvent] = []

    init(_ hp: HeadphoneController,
         timeout: TimeInterval = 3,
         pollInterval: TimeInterval = 0.05,
         pause: @escaping @MainActor (TimeInterval) async -> Void = { try? await Task.sleep(nanoseconds: UInt64($0 * 1_000_000_000)) },
         switches: (() -> [AutoSwitchRecord])? = nil,
         appVersion: String = HardwareSelfTest.bundleVersion) {
        self.hp = hp
        self.timeout = timeout
        self.pollInterval = pollInterval
        self.pause = pause
        self.switches = switches ?? { ReviewPrompt.shared.recentSwitches }
        self.appVersion = appVersion
    }

    nonisolated static var bundleVersion: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] as? String ?? "?") (\(info?["CFBundleVersion"] as? String ?? "?"))"
    }

    func run() async -> Report {
        var report = Report(header: header(), steps: [], switches: [], note: nil)
        guard hp.state == .connected, !hp.isDemo else {
            report.note = "Not run: no headphones connected."
            report.switches = switches()
            return report
        }
        guard hp.adapterKind == .sony else {
            report.steps = macLayerSteps()
            report.header = header()
            report.switches = switches()
            return report
        }
        let previousTap = hp.sonyTap
        hp.sonyTap = { [weak self] event in
            previousTap?(event)
            self?.events.append(event)
        }
        defer { hp.sonyTap = previousTap }

        if let original = hp.dsee {
            for value in [!original, original] {
                report.steps.append(await step("DSEE Extreme \(value ? "on" : "off")", expected: value ? "on" : "off",
                                               readBack: .dsee, writes: 0xe8) {
                    self.hp.performHotKey(.toggleDsee)
                } reported: { update in
                    if case .dsee(let on) = update { return on ? "on" : "off" }
                    return nil
                })
            }
        } else {
            report.note = "DSEE Extreme: not reported by this model, skipped."
        }

        if hp.noiseMode != nil {
            let original = hp.noiseMode
            let modes = hp.hotkeyCycle.modes
            for _ in modes {
                let target = hp.hotkeyCycle.next(after: hp.noiseMode)
                report.steps.append(await step("Shortcut → \(target.rawValue)", expected: target.rawValue,
                                               readBack: .ambient, writes: 0x68) {
                    self.hp.performHotKey(.cycleMode)
                } reported: { update in
                    if case .ambient(let mode, _, _, _) = update { return mode.rawValue }
                    return nil
                })
            }
            if let original, hp.noiseMode != original { hp.setNoiseMode(original) }
        }
        report.header = header()
        report.switches = switches()
        return report
    }

    /// Runs one action, asks the headphone for the setting and waits for its answer.
    private func step(_ name: String, expected: String, readBack: SonyReadBack, writes opcode: UInt8,
                      action: () -> Void, reported value: (SonyUpdate) -> String?) async -> Step {
        let start = Date()
        let mark = events.count
        action()
        hp.readBackSony(readBack)
        var last: String?
        var sent: [UInt8]?
        var elapsed: TimeInterval = 0
        while true {
            for event in events[mark...] {
                switch event {
                case .sent(let payload) where payload.first == opcode && sent == nil: sent = payload
                case .reported(let update): if let v = value(update) { last = v }
                default: break
                }
            }
            if last == expected || elapsed >= timeout || hp.state != .connected { break }
            await pause(pollInterval)
            elapsed += pollInterval
        }
        let outcome: Outcome = last == expected ? .ok : (last == nil ? .noAnswer : .mismatch)
        return Step(name: name, expected: expected, sent: sent, reported: last, outcome: outcome,
                    milliseconds: Int(Date().timeIntervalSince(start) * 1000))
    }

    /// Headphones without Sony's session (any brand): what macOS and the brand adapter report.
    /// Nothing is sent to the headphones beyond the adapter's own read-only requests.
    private func macLayerSteps() -> [Step] {
        let start = Date()
        func ms() -> Int { Int(Date().timeIntervalSince(start) * 1000) }
        var steps = [Step(name: "Connection (macOS)", expected: "connected", sent: nil, reported: "connected",
                          outcome: .ok, milliseconds: ms())]
        let levels = [hp.battery, hp.batteryLeft, hp.batteryRight, hp.batteryCase].compactMap { $0 }
        steps.append(Step(name: "Battery", expected: "level", sent: nil,
                          reported: levels.isEmpty ? nil : levels.map { "\($0)%" }.joined(separator: "/"),
                          outcome: levels.isEmpty ? .noAnswer : .ok, milliseconds: ms()))
        for (field, value) in (hp.activeAdapter as? SelfTestReporting)?.selfTestFields ?? [] {
            steps.append(Step(name: field, expected: "answer", sent: nil, reported: value,
                              outcome: value == nil ? .noAnswer : .ok, milliseconds: ms()))
        }
        return steps
    }

    private func header() -> [String] {
        let os = ProcessInfo.processInfo.operatingSystemVersion
        var lines = [
            "Headphone Dial hardware self-test",
            "App \(appVersion) · \(hp.buildChannel.rawValue) · macOS \(os.majorVersion).\(os.minorVersion).\(os.patchVersion)"
        ]
        if hp.adapterKind == .sony {
            lines.append("Model \(hp.model.displayName) · firmware \(hp.firmware ?? "?") · protocol \(hp.sonyProtocol == .v1 ? "v1" : "v2")")
        } else {
            lines.append("Model \(Self.catalogModel(hp.brandMatch)) · firmware \(hp.firmware ?? "?")")
        }
        lines += Self.deviceLines(hp)
        return lines
    }

    /// The model as the catalog names it, never the headphones' Bluetooth name.
    static func catalogModel(_ match: BrandMatch?) -> String {
        guard let match else { return "unknown brand" }
        if let model = match.model { return "\(match.brand.displayName) \(model.name)" }
        if !match.candidates.isEmpty {
            return "\(match.brand.displayName) (one of: \(match.candidates.map(\.name).joined(separator: ", ")))"
        }
        return "\(match.brand.displayName) (model unknown)"
    }

    /// How the model was recognised, without the matched text (a name can hold a person's name).
    static func matchReason(_ match: BrandMatch?) -> String {
        switch match?.reason {
        case .modelName?: return "model name"
        case .familyName?: return "family name"
        case .productID?: return "product ID"
        case .fastPairModel?: return "Fast Pair model ID"
        case .serviceUUID?: return "service UUID"
        case .brandName?: return "brand name"
        case .vendorID?: return "vendor ID"
        case .deviceInfo?: return "LE device information"
        case nil: return "-"
        }
    }

    static func capabilityNames(_ caps: HeadphoneCapabilities) -> [String] {
        let names: [(HeadphoneCapabilities, String)] = [
            (.connection, "connection"), (.playOnMac, "playOnMac"), (.autoSwitch, "autoSwitch"), (.battery, "battery"),
            (.noiseControl, "noiseControl"), (.ambientLevel, "ambientLevel"), (.equalizer, "equalizer"),
            (.speakToChat, "speakToChat"), (.soundQuality, "soundQuality"), (.buttons, "buttons"),
            (.multipoint, "multipoint"), (.deviceSettings, "deviceSettings"), (.firmware, "firmware"), (.powerOff, "powerOff")
        ]
        return names.filter { caps.contains($0.0) }.map(\.1)
    }

    /// Adapter, badge, match and capabilities: shared by the self-test and "Report my device".
    static func deviceLines(_ hp: HeadphoneController) -> [String] {
        let badge: String
        switch hp.supportBadge {
        case .tested: badge = "verified (WH-1000XM5 only)"
        case .experimental: badge = "experimental"
        case .adapter: badge = "brand adapter"
        case .macOS: badge = "macOS layer"
        case .planned: badge = "planned"
        }
        var lines = [
            "Adapter \(hp.adapterKind.rawValue) · \(badge) · control \(hp.controlLevel.rawValue) · recognised by \(matchReason(hp.brandMatch))",
            "Capabilities: \(capabilityNames(hp.capabilities).joined(separator: ", "))"
        ]
        // The PnP record names the product, not the person: it lets us add a model we do not know yet.
        let identity = hp.selectedSony?.identity ?? hp.activeAdapter?.identity
        if let vendor = identity?.vendorID {
            lines.append(String(format: "PnP vendor 0x%04X product %@", vendor, identity?.productID.map { String(format: "0x%04X", $0) } ?? "?"))
        }
        return lines
    }

    /// "Report my device": the model, the adapter and what it read, without name, address or serial.
    static func deviceReport(_ hp: HeadphoneController, appVersion: String = HardwareSelfTest.bundleVersion) -> String {
        let os = ProcessInfo.processInfo.operatingSystemVersion
        var lines = [
            "Headphone Dial device report",
            "App \(appVersion) · \(hp.buildChannel.rawValue) · macOS \(os.majorVersion).\(os.minorVersion).\(os.patchVersion)",
            "Model \(hp.adapterKind == .sony ? hp.model.displayName : catalogModel(hp.brandMatch)) · firmware \(hp.firmware ?? "?")",
            "State \(hp.state == .connected ? "connected" : "not connected")"
        ]
        lines += deviceLines(hp)
        let battery = [hp.battery, hp.batteryLeft, hp.batteryRight, hp.batteryCase].contains { $0 != nil }
        lines.append("Battery readable: \(battery ? "yes" : "no")")
        for (field, value) in (hp.activeAdapter as? SelfTestReporting)?.selfTestFields ?? [] {
            lines.append("\(field): \(value ?? "-")")
        }
        return lines.joined(separator: "\n")
    }

    static func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}

/// A brand adapter that can add what it read to the self-test and device report. Values are
/// protocol data (model ID, firmware, levels, raw replies), never names, addresses or serials.
@MainActor
protocol SelfTestReporting {
    var selfTestFields: [(String, String?)] { get }
}
