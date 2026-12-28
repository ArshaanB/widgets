import Foundation

/// Week math. Matches Fitness Tracker's WeeklyStats: weeks start on Monday,
/// every finished workout counts, and an unfinished week never breaks a streak.
struct GymStats {
    let calendar: Calendar
    let now: Date
    let goal: Int
    private let workouts: [Date]
    private let counts: [Date: Int]
    private let currentWeek: Date

    init(workoutDates: [Date], goal: Int, now: Date, calendar: Calendar) {
        var calendar = calendar
        calendar.firstWeekday = 2
        self.calendar = calendar
        self.now = now
        self.goal = max(1, goal)
        workouts = workoutDates.filter { $0 <= now }
        var counts: [Date: Int] = [:]
        for date in workouts { counts[Self.weekStart(date, calendar), default: 0] += 1 }
        self.counts = counts
        currentWeek = Self.weekStart(now, calendar)
    }

    private static func weekStart(_ date: Date, _ calendar: Calendar) -> Date {
        calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
    }

    private func count(weeksAgo: Int) -> Int {
        guard let day = calendar.date(byAdding: .weekOfYear, value: -weeksAgo, to: currentWeek)
        else { return 0 }
        return counts[Self.weekStart(day, calendar)] ?? 0
    }

    var thisWeek: Int { count(weeksAgo: 0) }
    var remaining: Int { max(0, goal - thisWeek) }

    var streak: Int {
        var weeks = 0
        while count(weeksAgo: weeks + 1) >= goal { weeks += 1 }
        return weeks + (thisWeek >= goal ? 1 : 0)
    }

    /// Mean over the last 12 finished weeks.
    var average: Double {
        Double((1...12).reduce(0) { $0 + count(weeksAgo: $1) }) / 12
    }

    struct PlateGroup: Equatable {
        /// 0 for the month's first calendar week, so a week keeps its color.
        let week: Int
        /// First day of that week which falls in this month.
        let firstDay: Date
        let visits: Int
    }

    /// This month's visits, one group for each week that has any.
    var plates: [PlateGroup] {
        guard let month = calendar.dateInterval(of: .month, for: now) else { return [] }
        var groups: [PlateGroup] = []
        var start = month.start
        var week = 0
        while start < month.end {
            let end = min(calendar.dateInterval(of: .weekOfYear, for: start)?.end ?? month.end, month.end)
            let visits = workouts.count { $0 >= start && $0 < end }
            if visits > 0 { groups.append(PlateGroup(week: week, firstDay: start, visits: visits)) }
            guard end > start else { break }
            start = end
            week += 1
        }
        return groups
    }
}
