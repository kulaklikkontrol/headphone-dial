import XCTest

/// The battery chart on Stats: up to 1.8 (25) the axis covered only the samples (24 hours and 7 days
/// looked the same), showed seconds, and joined levels across hours without any measurement.
@MainActor
final class BatteryChartTests: XCTestCase {
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Europe/Istanbul")!
        return c
    }()
    private func date(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }
    private func sample(_ t: Date, _ level: Int) -> BatteryHistory.Sample { .init(t: t, level: level, charging: false) }
    private func chart(_ samples: [BatteryHistory.Sample], days: Int, now: Date) -> BatteryChartData {
        BatteryChartData(samples: samples, days: days, now: now, calendar: calendar)
    }

    func testAxisCoversTheChosenRangeWithTwoSamples() {
        let now = date(24, 14, 30)
        let two = [sample(date(24, 14, 20), 25), sample(date(24, 14, 23), 24)]
        let day = chart(two, days: 1, now: now), week = chart(two, days: 7, now: now)
        XCTAssertEqual(day.domain, date(23, 14, 30)...now)
        XCTAssertEqual(week.domain, date(17, 14, 30)...now)
        XCTAssertEqual(day.ticks, [date(23, 18), date(24, 0), date(24, 6), date(24, 12)])
        XCTAssertEqual(week.ticks, (18...24).map { date($0, 0) })
        XCTAssertEqual(day.count, 2)
        XCTAssertEqual(day.runs.count, 1)
    }

    func testPauseWithoutMeasurementSplitsTheLine() {
        let now = date(24, 20)
        let s = [sample(date(24, 9), 80), sample(date(24, 9, 30), 80),        // the 30 minute refresh of the same level
                 sample(date(24, 10, 15), 78),                                // 45 minutes: still one run
                 sample(date(24, 15), 60), sample(date(24, 15, 10), 59),
                 sample(date(24, 19), 50)]
        let runs = chart(s, days: 1, now: now).runs
        XCTAssertEqual(runs.map { $0.samples.map(\.level) }, [[80, 80, 78], [60, 59], [50]])
        XCTAssertEqual(Set(runs.map(\.id)).count, 3)
        let c = chart(s, days: 1, now: now), week = chart(s, days: 7, now: now)
        XCTAssertEqual(c.runs.map(c.isShort), [false, true, true], "10 minutes and one sample are dots")
        XCTAssertEqual(week.runs.map(week.isShort), [true, true, true])
    }

    func testSamplesOutsideTheRangeAreLeftOut() {
        let now = date(24, 12)
        let s = [sample(date(16, 12), 90), sample(date(20, 12), 70), sample(date(24, 11), 40)]
        XCTAssertEqual(chart(s, days: 1, now: now).count, 1)
        XCTAssertEqual(chart(s, days: 7, now: now).count, 2)
        XCTAssertEqual(chart([], days: 7, now: now).count, 0)
    }

    func testLabelsShowHoursWithoutSecondsAndStayInside() {
        let c = chart([], days: 1, now: date(24, 13))
        var format = c.labelFormat.locale(Locale(identifier: "tr_TR")); format.timeZone = calendar.timeZone
        XCTAssertEqual(c.ticks.map { $0.formatted(format) }, ["18:00", "00:00", "06:00", "12:00"])
        XCTAssertEqual(c.ticks.map(c.hasRoomForLabel), [true, true, true, false], "12:00 is one hour from the edge")
        var days = chart([], days: 7, now: date(24, 13)).labelFormat.locale(Locale(identifier: "en_US")); days.timeZone = calendar.timeZone
        XCTAssertEqual(date(24, 0).formatted(days), "Thu")
    }

    /// The clock changes: ticks stay on the full hours, none twice.
    func testDaylightSavingDay() {
        calendar.timeZone = TimeZone(identifier: "Europe/Berlin")!
        let now = calendar.date(from: DateComponents(year: 2026, month: 10, day: 25, hour: 20))!
        let t = chart([], days: 1, now: now).ticks
        XCTAssertEqual(t.map { calendar.component(.hour, from: $0) }, [0, 6, 12, 18])
        XCTAssertEqual(Set(t).count, t.count)
    }
}
