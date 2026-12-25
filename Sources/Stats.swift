import Foundation
import SwiftUI

// Everything here stays on this Mac (UserDefaults); nothing is sent anywhere.

// MARK: - Battery history and time-left estimate

@MainActor
final class BatteryHistory: ObservableObject {
    static let shared = BatteryHistory()

    struct Sample: Codable, Hashable {
        var t: Date
        var level: Int
        var charging: Bool
        /// Which headphones (nil before 1.8 (36)): two pairs must not share a line or an estimate.
        var device: String?
    }

    @Published private(set) var samples: [Sample] = []
    private let key = "batteryHistory"
    private let keep: TimeInterval = 7 * 24 * 3600

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key),
           let s = try? JSONDecoder().decode([Sample].self, from: data) { samples = s }
    }

    func record(level: Int, charging: Bool, device: String? = nil) {
        let now = Date()
        if let last = samples.last, last.level == level, last.charging == charging, last.device == device,
           now.timeIntervalSince(last.t) < 1800 { return }
        samples.append(Sample(t: now, level: level, charging: charging, device: device))
        samples.removeAll { now.timeIntervalSince($0.t) > keep }
        if let data = try? JSONEncoder().encode(samples) { defaults.set(data, forKey: key) }
    }

    func clear() {
        samples = []
        defaults.removeObject(forKey: key)
    }

    /// Hours of listening left, measured from the current discharge when possible.
    /// `measured` is false when the rated battery life was used instead.
    func estimate(level: Int, charging: Bool, ratedHours: Double, device: String? = nil) -> (hours: Double, measured: Bool)? {
        guard !charging, level > 0 else { return nil }
        // The current discharge run: samples after the last charge, without gaps over 3 h. Earbuds in the
        // case and headsets that are off charge unseen: then the level is simply higher the next time.
        var run: [Sample] = []
        for s in samples.reversed() where s.device == device {
            if s.charging { break }
            if let first = run.last, first.t.timeIntervalSince(s.t) > 3 * 3600 || first.level > s.level + 2 { break }
            run.append(s)
        }
        run.reverse()
        if let a = run.first, let b = run.last {
            let hours = b.t.timeIntervalSince(a.t) / 3600
            let drop = Double(a.level - b.level)
            if hours >= 0.33 && drop >= 3 {
                let perHour = drop / hours
                return (min(80, Double(level) / perHour), true)
            }
        }
        return (Double(level) / 100 * ratedHours, false)
    }
}

/// What the battery chart shows for "24 hours" or "7 days": the whole range on the axis, however few
/// samples there are, and one line per stretch of use.
struct BatteryChartData {
    struct Run: Identifiable {
        var samples: [BatteryHistory.Sample]
        var id: Date { samples[0].t }
    }

    /// While the headphones are connected a level is stored at least every 30 minutes
    /// (`BatteryHistory.record`), so a longer pause means that nothing was measured.
    static let maxPause: TimeInterval = 45 * 60

    let domain: ClosedRange<Date>
    let runs: [Run]
    /// Midnights for days, 00:00 / 06:00 / 12:00 / 18:00 for hours.
    let ticks: [Date]
    let labelFormat: Date.FormatStyle
    var count: Int { runs.reduce(0) { $0 + $1.samples.count } }

    init(samples: [BatteryHistory.Sample], days: Int, now: Date, calendar: Calendar = .current) {
        let start = now.addingTimeInterval(-Double(days) * 86400)
        domain = start...now
        var runs: [Run] = []
        for s in samples where domain.contains(s.t) {
            if let last = runs.last?.samples.last, last.device == s.device, s.t.timeIntervalSince(last.t) <= Self.maxPause {
                runs[runs.count - 1].samples.append(s)
            } else {
                runs.append(Run(samples: [s]))
            }
        }
        self.runs = runs
        let hours = days > 1 ? [0] : [0, 6, 12, 18]
        var ticks: [Date] = []
        var day = calendar.startOfDay(for: start)
        while day <= now {
            ticks += hours.compactMap { calendar.date(bySettingHour: $0, minute: 0, second: 0, of: day) }.filter(domain.contains)
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        self.ticks = ticks
        labelFormat = days > 1 ? .dateTime.weekday(.abbreviated) : .dateTime.hour().minute()
    }

    /// Too short to be seen as a line at this range: shown as a dot.
    func isShort(_ run: Run) -> Bool {
        guard let a = run.samples.first, let b = run.samples.last else { return true }
        return b.t.timeIntervalSince(a.t) < domain.upperBound.timeIntervalSince(domain.lowerBound) * 0.01
    }

    /// The label is drawn to the right of its line; close to the right edge it would leave the chart.
    func hasRoomForLabel(at tick: Date) -> Bool {
        domain.upperBound.timeIntervalSince(tick) >= domain.upperBound.timeIntervalSince(domain.lowerBound) * 0.1
    }
}

/// "14 sa 20 dk" / "14 h 20 min"
func durationText(hours: Double) -> String {
    let mins = Int((hours * 60).rounded())
    let f = DateComponentsFormatter()
    f.unitsStyle = .abbreviated
    f.allowedUnits = mins >= 60 ? [.hour, .minute] : [.minute]
    return f.string(from: TimeInterval(mins * 60)) ?? "\(mins)"
}

// MARK: - Listening habits

@MainActor
final class ListeningStats: ObservableObject {
    static let shared = ListeningStats()

    struct Day: Codable, Hashable, Identifiable {
        var id: String           // yyyy-MM-dd
        var connected: Double = 0  // seconds the headphones were connected to the app
        var playing: Double = 0    // seconds this Mac played audio through them
        var volumeSeconds: Double = 0  // Σ volume% × seconds while playing
        var avgVolume: Double? { playing > 0 ? volumeSeconds / playing : nil }
        var date: Date { date(in: .current) }
        /// Noon: some time zones have no midnight on the day daylight saving time starts.
        func date(in zone: TimeZone) -> Date {
            let p = id.split(separator: "-").compactMap { Int($0) }
            guard p.count == 3 else { return Date() }
            var c = Calendar(identifier: .gregorian)
            c.timeZone = zone
            return c.date(from: DateComponents(year: p[0], month: p[1], day: p[2], hour: 12)) ?? Date()
        }
    }

    @Published private(set) var days: [Day] = []
    private let key = "listeningStats"
    private var unsaved = 0.0

    /// yyyy-MM-dd in the time zone of the moment: the app runs for weeks and the Mac may travel, while a
    /// formatter keeps the zone it started with.
    nonisolated static func dayID(_ date: Date, in zone: TimeZone = .current) -> String {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = zone
        let d = c.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", d.year!, d.month!, d.day!)
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: key),
           let d = try? JSONDecoder().decode([Day].self, from: data) { days = d }
    }

    var today: Day { days.last { $0.id == Self.dayID(Date()) } ?? Day(id: Self.dayID(Date())) }

    /// The last 7 days, oldest first, including empty days.
    var week: [Day] {
        (0..<7).reversed().map { back in
            let id = Self.dayID(Calendar.current.date(byAdding: .day, value: -back, to: Date())!)
            return days.first { $0.id == id } ?? Day(id: id)
        }
    }

    func tick(seconds: Double, connected: Bool, playing: Bool, volume: Double?, now: Date = Date()) {
        guard connected || playing else { return }
        let id = Self.dayID(now)
        // Flying west brings the day before back: it continues, it does not start again.
        if !days.contains(where: { $0.id == id }) {
            days.append(Day(id: id))
            days.sort { $0.id < $1.id }
        }
        let i = days.lastIndex { $0.id == id }!
        if connected { days[i].connected += seconds }
        if playing {
            days[i].playing += seconds
            days[i].volumeSeconds += (volume ?? 0) * seconds
        }
        unsaved += seconds
        if unsaved >= 60 { save() }
    }

    func save() {
        unsaved = 0
        if days.count > 30 { days.removeFirst(days.count - 30) }
        if let data = try? JSONEncoder().encode(days) { defaults.set(data, forKey: key) }
    }

    func clear() {
        days = []
        defaults.removeObject(forKey: key)
    }
}
