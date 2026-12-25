import Foundation

/// Model characteristics from docs/protocols/sony-models.md, independent of
/// the negotiated protocol version. Which controls appear is decided by what the headphones answer
/// (`HeadphoneController.reportSony`), not by this table; only WH-1000XM5 is verified on hardware.
struct SonyModel: Equatable {
    enum Form: Equatable { case overEar, inEar }

    /// Protocol generation the source names for the model (sony-models.md); `nil` when it gives none.
    /// The version actually used is the one the init reply negotiates (`SonyFeatures.version`).
    enum Generation: String, Equatable { case v1, v2 }

    /// Source status in sony-models.md: the source owner tested it, the source lists it without a
    /// capture, or the source has nothing. Never a claim about this app; the app badge stays experimental.
    enum SourceStatus: String, Equatable { case sourceTested, experimental, awaitingTest }

    let displayName: String
    let form: Form
    /// Rated hours with noise cancelling, the prior for the remaining-time estimate. Models without a
    /// rating in the brand catalog use the generic default of their form.
    let batteryHoursWithANC: Double
    let generation: Generation?
    let sourceStatus: SourceStatus
    private let alternateNames: [String]

    private init(_ name: String, _ form: Form, hours: Double? = nil, _ generation: Generation?,
                 _ status: SourceStatus, aliases: [String] = []) {
        displayName = name
        self.form = form
        batteryHoursWithANC = hours ?? (form == .overEar ? 20 : 6)
        self.generation = generation
        sourceStatus = status
        alternateNames = aliases
    }

    static let wh1000xm5 = SonyModel("WH-1000XM5", .overEar, hours: 30, .v2, .sourceTested)
    static let wh1000xm6 = SonyModel("WH-1000XM6", .overEar, hours: 30, .v2, .experimental)
    static let unlisted = SonyModel("Sony", .overEar, hours: 20, nil, .awaitingTest)
    /// Sony names its earbuds WF-…; they report left, right and case batteries separately.
    static let unlistedEarbuds = SonyModel("Sony", .inEar, nil, .awaitingTest)

    /// The 19 models of docs/protocols/sony-models.md. Longer names come before names they contain.
    static let catalog: [SonyModel] = [
        SonyModel("WH-1000XM2", .overEar, .v1, .sourceTested),
        SonyModel("WH-1000XM3", .overEar, .v1, .sourceTested),
        SonyModel("WF-1000XM3", .inEar, .v1, .awaitingTest),
        SonyModel("WH-1000XM4", .overEar, hours: 30, .v1, .experimental),
        SonyModel("WF-1000XM4", .inEar, hours: 8, nil, .awaitingTest),
        .wh1000xm5,
        .wh1000xm6,
        SonyModel("WF-1000XM5", .inEar, hours: 8, .v2, .experimental),
        SonyModel("WF-1000XM6", .inEar, hours: 8, .v2, .experimental),
        SonyModel("LinkBuds S", .inEar, hours: 6, .v2, .awaitingTest, aliases: ["WF-LS900"]),
        SonyModel("LinkBuds Fit", .inEar, hours: 6, .v2, .awaitingTest, aliases: ["WF-LS910"]),
        SonyModel("LinkBuds Open", .inEar, hours: 6, .v2, .experimental, aliases: ["WF-L910"]),
        SonyModel("LinkBuds Clip", .inEar, .v2, .sourceTested, aliases: ["WF-LC900"]),
        SonyModel("WH-CH720N", .overEar, hours: 35, .v2, .experimental, aliases: ["WH-CH720"]),
        SonyModel("ULT WEAR", .overEar, hours: 30, .v2, .awaitingTest, aliases: ["WH-ULT900"]),
        SonyModel("WH-XB910N", .overEar, nil, .awaitingTest, aliases: ["WH-XB910"]),
        SonyModel("WF-C510", .inEar, .v2, .experimental),
        SonyModel("WF-C700N", .inEar, .v2, .sourceTested, aliases: ["WF-C700"]),
        SonyModel("WF-C710N", .inEar, .v2, .awaitingTest, aliases: ["WF-C710"])
    ]

    static func identify(_ bluetoothName: String) -> SonyModel {
        let name = bluetoothName.uppercased()
        return catalog.first { entry in
            name.contains(entry.displayName.uppercased()) || entry.alternateNames.contains(where: name.contains)
        } ?? (name.contains("WF-") ? .unlistedEarbuds : .unlisted)
    }

    var verifiedOnHardware: Bool { self == .wh1000xm5 }
    /// WH-1000XM5 (firmware 2.5.1) turns the touch panel back on about a second after it is switched
    /// off (hardware test, 2026-12-23), so the switch is not offered there.
    var keepsTouchPanelSetting: Bool { self != .wh1000xm5 }

    static func == (a: SonyModel, b: SonyModel) -> Bool { a.displayName == b.displayName }
}
