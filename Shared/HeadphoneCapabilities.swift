import Foundation

/// What the app can do with the connected headphones. The UI, profiles, rules, widgets and
/// Shortcuts only offer what is in this set; everything else stays hidden or passive.
struct HeadphoneCapabilities: OptionSet, Codable, Hashable, Sendable {
    let rawValue: Int
    init(rawValue: Int) { self.rawValue = rawValue }

    /// Connect / disconnect from the Mac.
    static let connection   = HeadphoneCapabilities(rawValue: 1 << 0)
    /// Move playback back to this Mac.
    static let playOnMac    = HeadphoneCapabilities(rawValue: 1 << 1)
    /// Move playback to the Mac automatically when audio starts here.
    static let autoSwitch   = HeadphoneCapabilities(rawValue: 1 << 2)
    /// Battery level (may still be unknown at runtime; the UI hides it while `nil`).
    static let battery      = HeadphoneCapabilities(rawValue: 1 << 3)
    /// Noise cancelling / ambient / off.
    static let noiseControl = HeadphoneCapabilities(rawValue: 1 << 4)
    /// Ambient sound level and focus on voice.
    static let ambientLevel = HeadphoneCapabilities(rawValue: 1 << 5)
    static let equalizer    = HeadphoneCapabilities(rawValue: 1 << 6)
    static let speakToChat  = HeadphoneCapabilities(rawValue: 1 << 7)
    /// DSEE / sound-quality priority.
    static let soundQuality = HeadphoneCapabilities(rawValue: 1 << 8)
    /// Touch panel, buttons, voice assistant.
    static let buttons      = HeadphoneCapabilities(rawValue: 1 << 9)
    /// Multipoint device list on the headphones.
    static let multipoint   = HeadphoneCapabilities(rawValue: 1 << 10)
    /// Auto pause, auto power off, voice guidance.
    static let deviceSettings = HeadphoneCapabilities(rawValue: 1 << 11)
    static let firmware     = HeadphoneCapabilities(rawValue: 1 << 12)
    static let powerOff     = HeadphoneCapabilities(rawValue: 1 << 13)

    /// Works with any paired Bluetooth headphones through macOS alone.
    static let basic: HeadphoneCapabilities = [.connection, .playOnMac, .autoSwitch, .battery]
    /// Settings that need the headphones' own control protocol.
    static let deviceControl: HeadphoneCapabilities = [.noiseControl, .ambientLevel, .equalizer, .speakToChat,
                                                       .soundQuality, .buttons, .multipoint, .deviceSettings,
                                                       .firmware, .powerOff]
    static let full: HeadphoneCapabilities = basic.union(deviceControl)

    var controlLevel: ControlLevel { isDisjoint(with: .deviceControl) ? .basic : .full }
}

enum ControlLevel: String, Codable, Sendable {
    /// Connection, playback switching and (where macOS reports it) battery.
    case basic
    /// The headphones' own settings too.
    case full

    var symbol: String {
        switch self {
        case .basic: return "circle.lefthalf.filled"
        case .full: return "checkmark.seal.fill"
        }
    }
}
