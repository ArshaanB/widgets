import Foundation

extension WidgetSnapshot {
    /// Made-up numbers for the widget gallery and tests.
    static func sample(now: Date, calendar: Calendar) -> WidgetSnapshot {
        let today = calendar.startOfDay(for: now)
        func day(_ daysAgo: Int) -> Date {
            calendar.date(byAdding: .day, value: -daysAgo, to: today) ?? today
        }
        let weights = [182.4, 182.0, 182.3, 181.5, 181.1, 181.4, 180.6, 180.2, 180.5,
                       179.6, 179.2, 179.5, 178.8, 178.2]
        return WidgetSnapshot(
            generatedAt: now, unit: "lbs", weeklyGoal: 3,
            bodyWeights: weights.enumerated().map { index, pounds in
                BodyWeight(measuredAt: day((weights.count - 1 - index) * 6), pounds: pounds)
            },
            workoutDates: (0..<90).filter { [0, 2, 4].contains($0 % 7) }.map(day).reversed())
    }
}
