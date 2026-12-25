import Foundation

enum SonyVersion: Equatable {
    case v1, v2
}

enum SonyUpdate: Equatable {
    case initialized
    case firmware(String)
    case battery(Int, Bool)
    case earbuds(Int?, Int?, Bool)
    case caseBattery(Int)
    case codec(PlaybackCodec)
    case ambient(ListeningMode, Int?, Bool, Bool?)
    case equalizerCapabilities([UInt8], Int, Int?)
    case equalizer(UInt8, Int?, [Int])
    case pauseWhenTakenOff(Bool)
    case voiceAssistant(AssistantChoice)
    case speakToChat(Bool)
    case quickAccess(TapShortcut?, TapShortcut?)
    case speakSettings(ConversationSensitivity?, ConversationResumeDelay?)
    case ncButton(ListeningButtonCycle)
    case autoPowerOff(RemovalShutdown)
    case touchPanel(Bool)
    case multipoint(Bool)
    case sidetone(Bool)
    case customButton(LegacyButtonAssignment)
    case dsee(Bool)
    case preferSoundQuality(Bool)
    case voiceGuidance(Bool)
    case capacity(Int)
    case pairingMode(Bool)
    case autoSourceSwitch(Bool)
    case pairedDevices([PairedDevice], Bool)
    case sourceResult(UInt8, String)
}

enum SonyWrite {
    case ambient(ListeningMode, Int, Bool)
    case autoAmbient(Bool, ListeningMode, Int, Bool)
    case selectEqualizer(UInt8)
    case customEqualizer(UInt8?, [Int])
    case speakToChat(Bool)
    case speakSettings(ConversationSensitivity?, ConversationResumeDelay?)
    case dsee(Bool)
    case preferSoundQuality(Bool)
    case touchPanel(Bool)
    case ncButton(ListeningButtonCycle)
    case quickAccess(TapShortcut?, TapShortcut?)
    case voiceAssistant(AssistantChoice)
    case pauseWhenTakenOff(Bool)
    case autoPowerOff(RemovalShutdown)
    case multipoint(Bool)
    case sidetone(Bool)
    case customButton(LegacyButtonAssignment)
    case powerOff
    case voiceGuidance(Bool)
    case switchSource(String)
    case connectSource(String)
    case disconnectSource(String)
    case forgetSource(String)
    case pairingMode(Bool)
    case autoSourceSwitch(Bool)
    case refreshDevices
}

/// Device-supplied parameters that affect subsequent reads and writes in a control session.
struct SonyFeatures {
    static let firmwareRead = SonyRequest([0x04, 0x02], isRead: true)

    private(set) var version: SonyVersion = .v2
    private(set) var peripheralType: UInt8 = 0x02
    private var hasInitialized = false
    private var ambientSubtype: UInt8?
    private var adaptiveAmbient: (enabled: UInt8, parameter: UInt8)?
    private var legacyNoiseType: UInt8 = 0x00
    private var equalizerMidpoint = 10
    private var ncButtonParameter: UInt8 = 0x35
    private var speakFocus: UInt8 = 0x00

    /// What a general setting slot (`D1`…`D4`) controls. The slots have no fixed meaning: each model
    /// names its own in the capability reply, e.g. `D2` is the touch panel on WH-1000XM3 but
    /// multipoint on WF-1000XM5.
    private enum SlotRole: String {
        case touchPanel = "TOUCH_PANEL_SETTING"
        case multipoint = "MULTIPOINT_SETTING"
        case sidetone = "SIDETONE_SETTING"
        case customButton = "ASSIGNABLE_KEY_SETTING"
    }

    /// True: ask every slot for its name and use only the ones recognised. False: the layout recorded
    /// on a real WH-1000XM5, whose session never asks for names.
    let namesSlots: Bool
    private var slotRoles: [UInt8: SlotRole] = [:]
    private var slotReplies: [UInt8: [UInt8]] = [:]

    init(namesSlots: Bool = false) {
        self.namesSlots = namesSlots
    }

    func batteryReads(earbuds: Bool) -> [SonyRequest] {
        let opcode: UInt8 = version == .v1 ? 0x10 : 0x22
        let subtypes: [UInt8]
        if earbuds {
            subtypes = version == .v1 ? [0x01, 0x02] : [0x09, 0x0a]
        } else {
            subtypes = [0x00]
        }
        return subtypes.enumerated().map { SonyRequest([opcode, $0.element], key: "pil-\($0.offset)", isRead: true) }
    }

    func initialReads(earbuds: Bool) -> [SonyRequest] {
        let prefix = [Self.firmwareRead] + batteryReads(earbuds: earbuds)
        let primary: [[UInt8]]
        let secondary: [[UInt8]]
        switch version {
        case .v1:
            primary = [
                [0x18, 0x00], [0x66, 0x02], [0x56, 0x01], [0xf6, 0x05], [0xfa, 0x05],
                [0xe6, 0x02], [0xe6, 0x01], [0xd6, 0xd2], [0xd6, 0xd1], [0xf6, 0x03], [0xf6, 0x04]
            ]
            secondary = [[0x46, 0x01, 0x01], [0x30, peripheralType], [0x32, peripheralType]]
        case .v2:
            primary = [
                [0x12, 0x02], [0x66, 0x17], [0x66, 0x19], [0x50, 0x00, 0x00], [0x50, 0x04, 0x00],
                [0x56, 0x00], [0xf6, 0x0c], [0xfa, 0x0c], [0xe6, 0x01], [0xe6, 0x02], [0xd6, 0xd2],
                [0xfa, 0x03], [0xf6, 0x0d], [0xf6, 0x04], [0xf6, 0x01], [0x26, 0x05], [0xd6, 0xd1]
            ]
            secondary = [[0x46, 0x01], [0x30, peripheralType], [0x32, peripheralType]]
        }
        let payloads = namesSlots ? primary.filter { $0.first != 0xd6 } + slotReads : primary
        var reads = prefix + payloads.map { SonyRequest($0, key: $0.first == 0x56 ? "eq-oku" : nil, isRead: true) }
        reads.append(contentsOf: secondary.map { SonyRequest($0, kind: .secondary, isRead: true) })
        reads.append(deviceListRequest())
        if version == .v2 { reads.append(SonyRequest([0x36, 0x01], kind: .secondary)) }
        return reads
    }

    /// Name (in English, so the reply carries the identifier) and then value of every slot.
    private var slotReads: [[UInt8]] {
        let slots: [UInt8] = version == .v1 ? [0xd1, 0xd2, 0xd3] : [0xd1, 0xd2, 0xd3, 0xd4]
        return slots.flatMap { [[0xd0, $0, 0x01], [0xd6, $0]] }
    }

    mutating func read(_ frame: SonyFrame) -> SonyUpdate? {
        let payload = frame.payload
        if frame.kind == .primary, payload.first == 0x01 {
            guard !hasInitialized else { return nil }
            hasInitialized = true
            version = payload.count == 4 ? .v1 : .v2
            peripheralType = version == .v1 ? 0x00 : 0x02
            return .initialized
        }
        guard payload.count >= 2 else { return nil }
        switch frame.kind {
        case .ack: return nil
        case .primary:
            if payload[0] == 0x05, payload[1] == 0x02, payload.count > 3,
               let text = String(bytes: payload[3...], encoding: .ascii) {
                return .firmware(text)
            }
            if namesSlots, (0xd1...0xd4).contains(payload[1]), [0xd1, 0xd7, 0xd9].contains(payload[0]) {
                return readNamedSlot(payload)
            }
            if version == .v1 { return readLegacy(payload) }
            return readCurrent(payload)
        case .secondary:
            return readSecondary(payload)
        }
    }

    private mutating func readNamedSlot(_ p: [UInt8]) -> SonyUpdate? {
        let slot = p[1]
        if p[0] == 0xd1 {
            // v2: slot, type, text format, name. v1: slot, text format, name.
            let lengthIndex = version == .v1 ? 3 : 4
            guard p.count > lengthIndex else { return nil }
            let end = lengthIndex + 1 + Int(p[lengthIndex])
            guard p.count >= end else { return nil }
            slotRoles[slot] = SlotRole(rawValue: String(decoding: p[(lengthIndex + 1)..<end], as: UTF8.self))
        } else {
            guard p.count >= 4 else { return nil }
            slotReplies[slot] = p
        }
        guard let role = slotRoles[slot], let reply = slotReplies[slot] else { return nil }
        let isSwitch = reply[2] == (version == .v1 ? 0x01 : 0x00)
        let isOn = reply[3] == (version == .v1 ? 0x01 : 0x00)
        switch role {
        case .touchPanel: return isSwitch ? .touchPanel(isOn) : nil
        case .multipoint: return isSwitch ? .multipoint(isOn) : nil
        case .sidetone: return isSwitch ? .sidetone(isOn) : nil
        case .customButton:
            guard version == .v1, !isSwitch else { return nil }
            return Self.customButton[reply[3]].map { .customButton($0) }
        }
    }

    /// The slot that holds a setting; `nil` when this headphone reported none.
    private func slot(for role: SlotRole) -> UInt8? {
        if namesSlots { return slotRoles.first { $0.value == role }?.key }
        switch role {
        case .touchPanel: return 0xd2
        case .multipoint: return version == .v2 ? 0xd1 : nil
        case .customButton: return version == .v1 ? 0xd1 : nil
        case .sidetone: return nil
        }
    }

    private func slotSwitch(_ role: SlotRole, _ enabled: Bool) -> [SonyRequest] {
        guard let slot = slot(for: role) else { return [] }
        return [SonyRequest(version == .v1
            ? [0xd8, slot, 0x01, enabled ? 0x01 : 0x00]
            : [0xd8, slot, 0x00, enabled ? 0x00 : 0x01])]
    }

    private mutating func readCurrent(_ p: [UInt8]) -> SonyUpdate? {
        switch (p[0], p[1]) {
        case (0x23, _), (0x25, _):
            return readBattery(p, earbudsSubtype: 0x09, caseSubtype: 0x0a)
        case (0x13, 0x02), (0x15, 0x02):
            guard p.count == 3 else { return nil }
            return .codec(codec(p[2]))
        case (0x67, 0x15), (0x67, 0x17), (0x67, 0x19),
             (0x69, 0x15), (0x69, 0x17), (0x69, 0x19):
            return readAmbient(p)
        case (0x51, 0x00), (0x51, 0x04):
            return readEqualizerCapabilities(p)
        case (0x57, 0x00), (0x59, 0x00):
            return readEqualizer(p)
        case (0xf7, 0x01), (0xf9, 0x01), (0x27, 0x01), (0x29, 0x01):
            guard p.count >= 3 else { return nil }
            return .pauseWhenTakenOff(p[2] == 0x00)
        case (0xf7, 0x04), (0xf9, 0x04):
            guard p.count >= 3, let assistant = Self.voiceAssistant[p[2]] else { return nil }
            return .voiceAssistant(assistant)
        case (0xf7, 0x0c), (0xf9, 0x0c):
            guard p.count >= 3 else { return nil }
            return .speakToChat(p[2] == 0x00)
        case (0xf7, 0x0d), (0xf9, 0x0d):
            guard p.count >= 5 else { return nil }
            return .quickAccess(Self.quickAccess[p[3]], Self.quickAccess[p[4]])
        case (0xfb, 0x0c), (0xfd, 0x0c):
            guard p.count >= 4 else { return nil }
            return .speakSettings(Self.sensitivity[p[2]], Self.timeout[p[3]])
        case (0xfb, 0x03), (0xfd, 0x03):
            guard p.count >= 7 else { return nil }
            ncButtonParameter = p[3]
            guard let mode = Self.ncButton[p[6]] else { return nil }
            return .ncButton(mode)
        case (0x27, 0x05), (0x29, 0x05):
            return readAutoPowerOff(p, offset: 2)
        case (0xd7, 0xd2), (0xd9, 0xd2):
            guard p.count >= 4 else { return nil }
            return .touchPanel(p[3] == 0x00)
        case (0xd7, 0xd1), (0xd9, 0xd1):
            guard p.count >= 4 else { return nil }
            return .multipoint(p[3] == 0x00)
        case (0xe7, 0x01), (0xe9, 0x01):
            guard p.count >= 3 else { return nil }
            return .dsee(p[2] == 0x01)
        case (0xe7, 0x02), (0xe9, 0x02):
            guard p.count >= 3 else { return nil }
            return .preferSoundQuality(p[2] == 0x00)
        default:
            return nil
        }
    }

    private mutating func readLegacy(_ p: [UInt8]) -> SonyUpdate? {
        switch (p[0], p[1]) {
        case (0x11, _), (0x13, _):
            return readBattery(p, earbudsSubtype: 0x01, caseSubtype: 0x02)
        case (0x19, _), (0x1b, _):
            guard p.count == 3 else { return nil }
            return .codec(codec(p[2]))
        case (0x67, 0x02), (0x69, 0x02):
            guard p.count >= 8 else { return nil }
            legacyNoiseType = p[3]
            let canceling = p[4] == 0x01 || (legacyNoiseType == 0x02 && p[4] == 0x02)
            let mode: ListeningMode = p[2] == 0x00 ? .off : (canceling ? .noiseCancelling : .ambient)
            return .ambient(mode, p[7] == 0 ? nil : ambientLevel(Int(p[7])), p[6] == 0x01, nil)
        case (0x57, 0x01), (0x59, 0x01):
            return readEqualizer(p)
        case (0xf7, 0x03), (0xf9, 0x03):
            guard p.count >= 4 else { return nil }
            return .pauseWhenTakenOff(p[3] == 0x01)
        case (0xf7, 0x04), (0xf9, 0x04):
            return readAutoPowerOff(p, offset: 3)
        case (0xf7, 0x05), (0xf9, 0x05):
            guard p.count >= 4 else { return nil }
            return .speakToChat(p[3] == 0x01)
        case (0xfb, 0x05), (0xfd, 0x05):
            guard p.count >= 6 else { return nil }
            speakFocus = p[4]
            return .speakSettings(Self.sensitivity[p[3]], Self.timeout[p[5]])
        case (0xd7, 0xd2), (0xd9, 0xd2):
            guard p.count >= 4 else { return nil }
            return .touchPanel(p[3] == 0x01)
        case (0xd7, 0xd1), (0xd9, 0xd1):
            guard p.count >= 4, let button = Self.customButton[p[3]] else { return nil }
            return .customButton(button)
        case (0xe7, 0x01), (0xe9, 0x01):
            guard p.count >= 4 else { return nil }
            return .preferSoundQuality(p[3] == 0x00)
        case (0xe7, 0x02), (0xe9, 0x02):
            guard p.count >= 4 else { return nil }
            return .dsee(p[3] == 0x01)
        default:
            return nil
        }
    }

    private mutating func readSecondary(_ p: [UInt8]) -> SonyUpdate? {
        switch (p[0], p[1]) {
        case (0x47, _), (0x49, _):
            if version == .v1 {
                guard p.count >= 4 else { return nil }
                return .voiceGuidance(p[3] == 0x01)
            }
            guard p[1] == 0x01, p.count >= 3 else { return nil }
            return .voiceGuidance(p[2] == 0x00)
        case (0x31, 0x00), (0x31, 0x02):
            guard p.count >= 4 else { return nil }
            return .capacity(Int(p[3]))
        case (0x33, 0x00), (0x33, 0x02), (0x35, 0x00), (0x35, 0x02):
            guard p.count >= 4 else { return nil }
            return .pairingMode(p[2] == 0x01 && p[3] == 0x00)
        case (0x37, 0x01), (0x39, 0x01):
            guard p.count >= 3 else { return nil }
            return .autoSourceSwitch(p[2] != 0x00)
        case (0x37, 0x00), (0x37, 0x02), (0x39, 0x00), (0x39, 0x02):
            guard let devices = readDeviceList(p) else { return nil }
            peripheralType = p[1]
            return .pairedDevices(devices, p[0] == 0x39)
        case (0x3d, 0x01):
            guard p.count >= 20, let address = Self.decodedAddress(p[3..<20]) else { return nil }
            return .sourceResult(p[2], address)
        default:
            return nil
        }
    }

    private func readBattery(_ p: [UInt8], earbudsSubtype: UInt8, caseSubtype: UInt8) -> SonyUpdate? {
        switch p[1] {
        case 0x00:
            guard p.count >= 4, p[2] <= 100 else { return nil }
            return .battery(Int(p[2]), p[3] == 0x01)
        case earbudsSubtype:
            guard p.count >= 6, p[2] <= 100, p[4] <= 100 else { return nil }
            let left = p[2] == 0 ? nil : Int(p[2])
            let right = p[4] == 0 ? nil : Int(p[4])
            let charging = (left != nil && p[3] == 0x01) || (right != nil && p[5] == 0x01)
            return .earbuds(left, right, charging)
        case caseSubtype:
            guard p.count >= 4, p[2] <= 100 else { return nil }
            return .caseBattery(Int(p[2]))
        default:
            return nil
        }
    }

    private func codec(_ code: UInt8) -> PlaybackCodec {
        switch code {
        case 0x01: return .sbc
        case 0x02: return .aac
        case 0x10: return .ldac
        case 0x20: return .aptx
        case 0x21: return .aptxHD
        case 0x30: return .lc3
        default: return .unknown
        }
    }

    private mutating func readAmbient(_ p: [UInt8]) -> SonyUpdate? {
        let subtype = p[1]
        guard p.count >= 7, ambientSubtype.map({ subtype >= $0 }) ?? true else { return nil }

        let mode: ListeningMode
        if p[3] == 0x00 {
            mode = .off
        } else {
            switch p[4] {
            case 0x00: mode = .noiseCancelling
            case 0x01: mode = .ambient
            default: return nil
            }
        }

        ambientSubtype = subtype
        if subtype == 0x19, p.count >= 9 {
            adaptiveAmbient = (p[7], p[8])
        }
        return .ambient(mode, ambientLevel(Int(p[6])), p[5] == 0x01,
                        adaptiveAmbient.map { $0.enabled == 0x01 })
    }

    private func ambientLevel(_ level: Int) -> Int {
        min(20, max(1, level))
    }

    private mutating func readEqualizerCapabilities(_ p: [UInt8]) -> SonyUpdate? {
        guard p.count >= 5 else { return nil }
        var offset = 5
        var presets: [UInt8] = []
        for _ in 0..<Int(p[4]) {
            guard offset + 2 <= p.count else { return nil }
            let id = p[offset]
            offset += 2 + Int(p[offset + 1])
            guard offset <= p.count else { return nil }
            presets.append(id)
        }
        if !presets.isEmpty, !presets.contains(0x00) {
            presets.insert(0x00, at: 0)
        }
        let stepCount = Int(p[3])
        let midpoint = stepCount.isMultiple(of: 2) ? nil : (stepCount - 1) / 2
        if let midpoint { equalizerMidpoint = midpoint }
        return .equalizerCapabilities(presets, Int(p[2]), midpoint)
    }

    private func readEqualizer(_ p: [UInt8]) -> SonyUpdate? {
        guard p.count >= 4 else { return nil }
        let count = Int(p[3])
        let end = 4 + count
        guard p.count >= end else { return nil }
        let midpoint = midpoint(for: count)
        let values = p[4..<end].map { Int($0) - midpoint }
        if count == 6 {
            return .equalizer(p[2], values[0], Array(values.dropFirst()))
        }
        return .equalizer(p[2], nil, values)
    }

    private func midpoint(for valueCount: Int) -> Int {
        if version == .v1 || valueCount == 6 { return 10 }
        if valueCount == 10 && equalizerMidpoint == 10 { return 6 }
        return equalizerMidpoint
    }

    private func readAutoPowerOff(_ p: [UInt8], offset: Int) -> SonyUpdate? {
        guard p.count >= offset + 2, p[offset + 1] == 0x00 else { return nil }
        switch p[offset] {
        case 0x10: return .autoPowerOff(.whenTakenOff)
        case 0x11: return .autoPowerOff(.off)
        default: return nil
        }
    }

    private func readDeviceList(_ p: [UInt8]) -> [PairedDevice]? {
        guard p.count >= 3 else { return nil }
        let nameLengthOffset = p[1] == 0x02 ? 21 : 18
        var offset = 3
        var records: [(address: String, slot: UInt8, name: String)] = []
        for _ in 0..<Int(p[2]) {
            let nameLengthIndex = offset + nameLengthOffset
            guard nameLengthIndex < p.count,
                  let address = Self.decodedAddress(p[offset..<(offset + 17)]) else { return nil }
            let slot = p[offset + 17]
            let nameStart = nameLengthIndex + 1
            let nameEnd = nameStart + Int(p[nameLengthIndex])
            guard nameEnd <= p.count else { return nil }
            // A long name can be cut inside a letter: that must not cost the whole list.
            let name = String(decoding: p[nameStart..<nameEnd], as: UTF8.self)
            records.append((address, slot, name))
            offset = nameEnd
        }
        let playingSlot = offset < p.count ? p.last : nil
        return records.map { record in
            PairedDevice(mac: record.address, name: record.name, connected: record.slot != 0,
                         playing: record.slot != 0 && record.slot == playingSlot)
        }
    }

    private static func decodedAddress(_ bytes: ArraySlice<UInt8>) -> String? {
        guard bytes.count == 17 else { return nil }
        for (index, byte) in bytes.enumerated() {
            if index % 3 == 2 {
                guard byte == 0x3a else { return nil }
            } else {
                guard (0x30...0x39).contains(byte) || (0x41...0x46).contains(byte) ||
                        (0x61...0x66).contains(byte) else { return nil }
            }
        }
        return String(decoding: bytes, as: UTF8.self).uppercased()
    }

    private static let sensitivity: [UInt8: ConversationSensitivity] = [0x00: .auto, 0x01: .high, 0x02: .low]
    private static let timeout: [UInt8: ConversationResumeDelay] = [0x00: .short, 0x01: .standard, 0x02: .long, 0x03: .off]
    private static let ncButton: [UInt8: ListeningButtonCycle] = [0x01: .allModes, 0x02: .cancellingAndAmbient, 0x03: .cancellingAndOff, 0x04: .ambientAndOff]
    private static let customButton: [UInt8: LegacyButtonAssignment] = [0x00: .ambientControl, 0x01: .google, 0x02: .alexa]
    private static let quickAccess: [UInt8: TapShortcut] = [0x00: .off, 0x01: .spotify]
    private static let voiceAssistant: [UInt8: AssistantChoice] = [0x30: .mobile, 0x31: .google, 0x32: .alexa, 0xff: .off]
}

/// Settings whose current value the hardware self-test asks the headphone to report.
enum SonyReadBack: Equatable {
    case ambient, dsee
}

/// What the hardware self-test sees on the control channel.
enum SonyTapEvent: Equatable {
    case sent([UInt8])
    case reported(SonyUpdate)
}

extension SonyFeatures {
    /// The same reads the session opens with, sent again on their own.
    func readBack(_ setting: SonyReadBack) -> SonyRequest {
        switch setting {
        case .ambient: return SonyRequest(version == .v1 ? [0x66, 0x02] : [0x66, ambientSubtype ?? 0x17])
        case .dsee: return SonyRequest(version == .v1 ? [0xe6, 0x02] : [0xe6, 0x01])
        }
    }

    mutating func requests(for write: SonyWrite) -> [SonyRequest] {
        switch write {
        case .ambient(let mode, let level, let focus):
            return [ambientRequest(mode: mode, level: level, focus: focus)]
        case .autoAmbient(let enabled, let mode, let level, let focus):
            guard version == .v2, ambientSubtype == 0x19 else { return [] }
            adaptiveAmbient = (enabled ? 0x01 : 0x00, adaptiveAmbient?.parameter ?? 0)
            return [ambientRequest(mode: mode, level: level, focus: focus)]
        case .selectEqualizer(let preset):
            let subtype: UInt8 = version == .v1 ? 0x01 : 0x00
            return [SonyRequest([0x58, subtype, preset, 0x00], key: "eq"),
                    SonyRequest([0x56, subtype], key: "eq-oku")]
        case .customEqualizer(let preset, let values):
            guard values.count <= UInt8.max else { return [] }
            let editablePreset = preset.flatMap { $0 >= 0xa0 ? $0 : nil } ?? 0xa0
            let midpoint = midpoint(for: values.count)
            let bytes = values.map { UInt8(min(255 - midpoint, max(-midpoint, $0)) + midpoint) }
            let header: [UInt8] = version == .v1 ? [0x58, 0x01, 0xff] : [0x58, 0x00, editablePreset]
            return [SonyRequest(header + [UInt8(values.count)] + bytes, key: "eq")]
        case .speakToChat(let enabled):
            let payload: [UInt8] = version == .v1
                ? [0xf8, 0x05, 0x01, enabled ? 0x01 : 0x00]
                : [0xf8, 0x0c, enabled ? 0x00 : 0x01, 0x01]
            return [SonyRequest(payload)]
        case .speakSettings(let sensitivity, let timeout):
            let sensitivityCode = Self.code(for: sensitivity ?? .auto, in: Self.sensitivity) ?? 0x00
            let timeoutCode = Self.code(for: timeout ?? .standard, in: Self.timeout) ?? 0x01
            let payload: [UInt8] = version == .v1
                ? [0xfc, 0x05, 0x00, sensitivityCode, speakFocus, timeoutCode]
                : [0xfc, 0x0c, sensitivityCode, timeoutCode]
            return [SonyRequest(payload)]
        case .dsee(let enabled):
            let code: UInt8 = enabled ? 0x01 : 0x00
            return [SonyRequest(version == .v1 ? [0xe8, 0x02, 0x00, code] : [0xe8, 0x01, code])]
        case .preferSoundQuality(let enabled):
            let code: UInt8 = enabled ? 0x00 : 0x01
            return [SonyRequest(version == .v1 ? [0xe8, 0x01, 0x00, code] : [0xe8, 0x02, code])]
        case .touchPanel(let enabled):
            return slotSwitch(.touchPanel, enabled)
        case .ncButton(let mode):
            guard version == .v2, let code = Self.code(for: mode, in: Self.ncButton) else { return [] }
            return [SonyRequest([0xfc, 0x03, 0x01, ncButtonParameter, 0x01, 0x00, code])]
        case .quickAccess(let double, let triple):
            guard version == .v2 else { return [] }
            let doubleCode = Self.code(for: double ?? .off, in: Self.quickAccess) ?? 0x00
            let tripleCode = Self.code(for: triple ?? .off, in: Self.quickAccess) ?? 0x00
            return [SonyRequest([0xf8, 0x0d, 0x02, doubleCode, tripleCode])]
        case .voiceAssistant(let assistant):
            guard version == .v2, let code = Self.code(for: assistant, in: Self.voiceAssistant) else { return [] }
            return [SonyRequest([0xf8, 0x04, code])]
        case .pauseWhenTakenOff(let enabled):
            let payload: [UInt8] = version == .v1
                ? [0xf8, 0x03, 0x00, enabled ? 0x01 : 0x00]
                : [0xf8, 0x01, enabled ? 0x00 : 0x01]
            return [SonyRequest(payload)]
        case .autoPowerOff(let mode):
            let code: UInt8 = mode == .whenTakenOff ? 0x10 : 0x11
            return [SonyRequest(version == .v1 ? [0xf8, 0x04, 0x01, code, 0x00] : [0x28, 0x05, code, 0x00])]
        case .multipoint(let enabled):
            let change = slotSwitch(.multipoint, enabled)
            guard version == .v2, !change.isEmpty else { return change }
            return change + [SonyRequest([0x98, 0x00, 0x06, 0x01])]
        case .sidetone(let enabled):
            return slotSwitch(.sidetone, enabled)
        case .customButton(let button):
            guard version == .v1, let slot = slot(for: .customButton),
                  let code = Self.code(for: button, in: Self.customButton) else { return [] }
            return [SonyRequest([0xd8, slot, 0x02, code])]
        case .powerOff:
            return [SonyRequest(version == .v1 ? [0x22, 0x00, 0x01] : [0x24, 0x03, 0x01])]
        case .voiceGuidance(let enabled):
            let payload: [UInt8] = version == .v1
                ? [0x48, 0x01, 0x01, enabled ? 0x01 : 0x00]
                : [0x48, 0x01, enabled ? 0x00 : 0x01]
            return [SonyRequest(payload, kind: .secondary)]
        case .switchSource(let address):
            return sourceRequest([0x3c, 0x01], address: address)
        case .connectSource(let address):
            return sourceRequest([0x3c, peripheralType, 0x01], address: address)
        case .disconnectSource(let address):
            return sourceRequest([0x3c, peripheralType, 0x00], address: address)
        case .forgetSource(let address):
            return sourceRequest([0x3c, peripheralType, 0x02], address: address)
        case .pairingMode(let enabled):
            return [SonyRequest([0x34, peripheralType, enabled ? 0x01 : 0x00, 0x00], kind: .secondary)]
        case .autoSourceSwitch(let enabled):
            return [SonyRequest([0x38, 0x01, enabled ? 0x01 : 0x00], kind: .secondary)]
        case .refreshDevices:
            return [deviceListRequest()]
        }
    }

    private func ambientRequest(mode: ListeningMode, level: Int, focus: Bool) -> SonyRequest {
        let level = UInt8(ambientLevel(level))
        let voice: UInt8 = focus ? 0x01 : 0x00
        if version == .v1 {
            let nc = mode == .noiseCancelling
            let ncValue: UInt8 = nc ? (legacyNoiseType == 0x02 ? 0x02 : 0x01) : 0x00
            return SonyRequest([0x68, 0x02, mode == .off ? 0x00 : 0x11,
                                legacyNoiseType, ncValue, 0x01, voice, nc ? 0x00 : level], key: "ortam")
        }
        let subtype = ambientSubtype ?? 0x17
        var payload: [UInt8] = [0x68, subtype, 0x01, mode == .off ? 0x00 : 0x01,
                               mode == .ambient ? 0x01 : 0x00, voice, level]
        if subtype == 0x19 {
            let bytes = adaptiveAmbient ?? (0x00, 0x00)
            payload.append(contentsOf: [bytes.enabled, bytes.parameter])
        }
        return SonyRequest(payload, key: "ortam")
    }

    private func sourceRequest(_ prefix: [UInt8], address: String) -> [SonyRequest] {
        let bytes = Array(DeviceIdentity.normalizedAddress(address).utf8)
        guard Self.decodedAddress(bytes[...]) != nil else { return [] }
        return [SonyRequest(prefix + bytes, kind: .secondary, key: "kaynak")]
    }

    private func deviceListRequest() -> SonyRequest {
        SonyRequest([0x36, peripheralType], kind: .secondary, key: "liste")
    }

    private static func code<Value: Equatable>(for value: Value, in mapping: [UInt8: Value]) -> UInt8? {
        mapping.first { $0.value == value }?.key
    }
}
