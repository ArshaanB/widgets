import SwiftUI
import XCTest
@testable import WeightGymWidget

final class WeightGymWidgetTests: XCTestCase {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Toronto")!
        calendar.locale = Locale(identifier: "en_US")
        return calendar
    }()

    private func date(_ month: Int, _ day: Int, _ hour: Int = 12, year: Int = 2026) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    /// Wednesday, December 23. Weeks of 2, 3, 1, 4, 3, 3, 2, 3, 3, 3, 4 and 2.
    private var workouts: [Date] {
        let counts = [2, 3, 1, 4, 3, 3, 2, 3]
        let monday = date(10, 5, 17)
        let early = counts.enumerated().flatMap { week, count in
            (0..<count).map { calendar.date(byAdding: .day, value: week * 7 + $0, to: monday)! }
        }
        return early + [1, 3, 5, 8, 10, 12, 14, 16, 17, 19, 21, 23].map { date(12, $0, 9) }
    }

    private func stats(_ dates: [Date], goal: Int = 3, now: Date? = nil) -> GymStats {
        GymStats(workoutDates: dates, goal: goal, now: now ?? date(12, 23), calendar: calendar)
    }

    func testWeekNumbers() {
        let stats = stats(workouts)
        XCTAssertEqual(stats.thisWeek, 2)
        XCTAssertEqual(stats.remaining, 1)
        XCTAssertEqual(stats.streak, 4)
        XCTAssertEqual(stats.average, 31.0 / 12, accuracy: 0.001)
    }

    func testStreakCountsThisWeekOnlyOnceTheGoalIsMet() {
        XCTAssertEqual(stats(workouts + [date(12, 23, 11)]).streak, 5)
        XCTAssertEqual(stats([]).streak, 0)
    }

    func testSundayBelongsToTheWeekThatStartedOnMonday() {
        let sunday = date(12, 20, 23)
        XCTAssertEqual(stats([sunday], now: date(12, 20, 23)).thisWeek, 1)
        XCTAssertEqual(stats([sunday], now: date(12, 21, 0)).thisWeek, 0)
    }

    func testPlatesCoverOnlyThisMonthAndKeepTheirWeek() {
        let groups = stats(workouts).plates
        XCTAssertEqual(groups.map(\.visits), [3, 3, 4, 2])
        XCTAssertEqual(groups.map(\.week), [0, 1, 2, 3])
        XCTAssertEqual(groups.map { calendar.component(.day, from: $0.firstDay) }, [1, 7, 14, 21])
        XCTAssertEqual(stats([date(11, 30), date(12, 15)]).plates.map(\.week), [2])
    }

    func testHeadlineTurnsEveryFourHours() {
        let turns = (0..<18).map { Headline.at(date(12, 21, 0).addingTimeInterval(Double($0) * 4 * 3600),
                                               calendar: calendar) }
        for (a, b) in zip(turns, turns.dropFirst()) { XCTAssertNotEqual(a, b) }
        for start in stride(from: 0, to: 18, by: 3) { XCTAssertEqual(Set(turns[start..<start + 3]).count, 3) }
        // The order moves on at local midnight, not at some other hour.
        XCTAssertEqual(Set([12, 16, 20].map { Headline.at(date(12, 23, $0), calendar: calendar) }).count, 3)
        XCTAssertEqual(Headline.at(date(12, 21, 8), calendar: calendar),
                       Headline.at(date(12, 21, 11), calendar: calendar))
    }

    func testChangesAcrossDaylightSaving() {
        // Clocks go back on November 1, 2026, and forward on March 14, 2027.
        for start in [date(10, 31, 21), date(3, 13, 21, year: 2027)] {
            let turns = Headline.changes(after: start, count: 12, calendar: calendar)
            XCTAssertEqual(turns.count, 12)
            XCTAssertEqual(turns, Array(Set(turns)).sorted())
            XCTAssertEqual(turns.map { calendar.component(.hour, from: $0) },
                           [0, 4, 8, 12, 16, 20, 0, 4, 8, 12, 16, 20])
        }
    }

    func testWords() {
        let now = stats(workouts)
        XCTAssertEqual(Headline.streak.words(now),
                       .init(number: "4", unit: "week streak", detail: "1 more gym visit keeps it going"))
        XCTAssertEqual(Headline.thisWeek.words(now),
                       .init(number: "1", unit: "to go this week", detail: "2 of 3 gym visits done"))
        XCTAssertEqual(Headline.average.words(now).number, "2.6")
        XCTAssertEqual(Headline.streak.words(stats([])).detail, "3 gym visits this week start one")
        let met = stats(workouts, goal: 2)
        XCTAssertEqual(Headline.thisWeek.words(met).detail, "Goal of 2 reached")
        XCTAssertEqual(Headline.streak.words(met).detail, "This week's goal is done")
    }

    private func trend(_ values: [(Date, Double)], unit: String = "lbs") -> WeightTrend {
        WeightTrend(values.map { .init(measuredAt: $0.0, pounds: $0.1) }, unit: unit,
                    now: date(12, 23), calendar: calendar)
    }

    func testWeightWords() {
        let twoWeights = [(date(10, 1), 182.4), (date(12, 22), 178.2)]
        XCTAssertEqual(trend(twoWeights).detail, "Down 4.2 lbs since Oct 1")
        XCTAssertEqual(trend(twoWeights, unit: "kg").detail, "Down 1.9 kg since Oct 1")
        XCTAssertEqual(trend([(date(12, 1), 180), (date(12, 22), 180)]).detail, "No change since Dec 1")
        XCTAssertEqual(trend([(date(10, 1), 180), (date(11, 3), 181)]).detail, "Last weighed Nov 3")
        XCTAssertEqual(trend([(date(3, 1), 180)]).latest?.value, 180)
        XCTAssertEqual(trend([]).detail, "Log your weight in Fitness Tracker")
        XCTAssertEqual(WeightTrend.format(180), "180")
        XCTAssertEqual(WeightTrend.format(1e20), "100000000000000000000")
    }

    func testOnePointADay() {
        let trend = trend([(date(12, 1), 180), (date(12, 22, 7), 179), (date(12, 22, 20), 178)])
        XCTAssertEqual(trend.points.map(\.value), [180, 178])
    }

    func testCurveStaysWithinItsPoints() {
        let points = [0, 5, 90, 100, 300].enumerated().map {
            CGPoint(x: CGFloat($0.element), y: [10, 80, 12, 70, 71][$0.offset])
        }
        let bounds = TrendCurve(points).line().cgPath.boundingBoxOfPath
        XCTAssertGreaterThanOrEqual(bounds.minY, 9.99)
        XCTAssertLessThanOrEqual(bounds.maxY, 80.01)
    }

    func testLowestSeesTheLineBetweenItsPoints() throws {
        let curve = TrendCurve([CGPoint(x: 0, y: 100), CGPoint(x: 160, y: 200), CGPoint(x: 300, y: 210)])
        let lowest = try XCTUnwrap(curve.lowest(upTo: 80))
        XCTAssertGreaterThan(lowest, 140)
        XCTAssertLessThan(lowest, 200)
        XCTAssertNil(TrendCurve([]).lowest(upTo: 80))
    }

    func testDecodesTheFileFromTheBrief() throws {
        let json = """
        {"version":1,"generatedAt":"2026-01-15T18:30:00Z","unit":"lbs","weeklyGoal":3,
         "bodyWeights":[{"measuredAt":"2026-01-14T07:10:00Z","pounds":150.5}],
         "workoutDates":["2026-01-12T17:00:00Z"]}
        """
        let snapshot = try WidgetSnapshot.decode(Data(json.utf8))
        XCTAssertEqual(snapshot.bodyWeights.first?.pounds, 150.5)
        XCTAssertThrowsError(try WidgetSnapshot.decode(
            Data(json.replacingOccurrences(of: "\"version\":1", with: "\"version\":2").utf8)))
    }

    /// Writes pictures of the widget for a person to look at.
    @MainActor
    func testRenderPictures() throws {
        let folder = URL(fileURLWithPath: "/tmp/weight-gym-pictures")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let weights = WidgetSnapshot.sample(now: date(12, 23), calendar: calendar).bodyWeights
        func snapshot(_ weights: [WidgetSnapshot.BodyWeight], _ workouts: [Date]) -> WidgetSnapshot {
            WidgetSnapshot(generatedAt: date(12, 23), unit: "lbs", weeklyGoal: 3,
                           bodyWeights: weights, workoutDates: workouts)
        }
        let normal = snapshot(weights, workouts)
        let rising = snapshot(zip(weights, weights.reversed()).map {
            .init(measuredAt: $0.measuredAt, pounds: $1.pounds)
        }, (1...31).map { date(12, $0, 9) })
        let full = CGSize(width: 342, height: 554)
        let cases: [(String, WidgetSnapshot?, Date, CGSize, Bool)] = [
            ("1-turn-a", normal, date(12, 23, 12), full, true),
            ("2-turn-b", normal, date(12, 23, 16), full, true),
            ("3-turn-c", normal, date(12, 23, 20), full, true),
            ("4-large", normal, date(12, 23, 12), CGSize(width: 342, height: 358), true),
            ("5-busy-rising", rising, date(12, 31, 12), CGSize(width: 372, height: 600), true),
            ("6-empty", nil, date(12, 23, 12), full, true),
            ("7-tinted", normal, date(12, 23, 12), full, false),
            ("8-few-falling", snapshot([weights[0], weights[6], weights[13]], workouts),
             date(12, 23, 12), full, true),
            ("9-unreadable", nil, date(12, 23, 12), full, true),
        ]
        for (name, snapshot, now, size, fullColor) in cases {
            let view = WeightGymView(snapshot: snapshot, now: now, calendar: calendar,
                                     isUnreadable: name.hasSuffix("unreadable"), fullColor: fullColor)
                .frame(width: size.width, height: size.height)
                // iOS doesn't draw the container background in our exact color,
                // so a gap in the widget's own background has to show here.
                .background(fullColor ? .pink : Palette.ground)
                .clipShape(RoundedRectangle(cornerRadius: 28))
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            let png = try XCTUnwrap(renderer.uiImage?.pngData())
            try png.write(to: folder.appendingPathComponent("\(name).png"))
        }
    }
}
