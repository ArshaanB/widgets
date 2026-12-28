import Foundation

/// The line above the barbell. Three of them take turns, four hours each.
enum Headline: Int, CaseIterable {
    case streak, thisWeek, average

    static let hours = 4

    /// Turns start at 00:00, 04:00, 08:00 and so on. The day shifts the order,
    /// so the same line isn't tied to the same time every day.
    static func at(_ date: Date, calendar: Calendar) -> Headline {
        let slot = calendar.component(.hour, from: date) / hours
        // Not `ordinality(of: .day, in: .era)`: it can turn over hours away from
        // local midnight.
        let origin = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        let day = calendar.dateComponents([.day], from: origin, to: calendar.startOfDay(for: date)).day ?? 0
        return allCases[abs(day + slot) % allCases.count]
    }

    /// The next `count` moments when the line changes. Includes every midnight,
    /// when the week or month can roll over.
    static func changes(after date: Date, count: Int, calendar: Calendar) -> [Date] {
        var result: [Date] = []
        var day = calendar.startOfDay(for: date)
        while result.count < count {
            for hour in stride(from: 0, to: 24, by: hours) where result.count < count {
                if let turn = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: day), turn > date {
                    result.append(turn)
                }
            }
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return result
    }

    struct Words: Equatable {
        let number: String
        let unit: String
        let detail: String
    }

    func words(_ stats: GymStats) -> Words {
        let left = stats.remaining
        switch self {
        case .streak:
            let detail = left == 0 ? "This week's goal is done"
                : stats.streak == 0 ? "\(visits(left)) this week \(left == 1 ? "starts" : "start") one"
                : "\(left) more gym \(left == 1 ? "visit keeps" : "visits keep") it going"
            return Words(number: "\(stats.streak)", unit: "week streak", detail: detail)
        case .thisWeek:
            if left == 0 {
                return Words(number: "\(stats.thisWeek)",
                             unit: stats.thisWeek == 1 ? "visit this week" : "visits this week",
                             detail: "Goal of \(stats.goal) reached")
            }
            return Words(number: "\(left)", unit: "to go this week",
                         detail: "\(stats.thisWeek) of \(visits(stats.goal)) done")
        case .average:
            return Words(number: String(format: "%.1f", stats.average), unit: "visits a week",
                         detail: "Your average over 12 weeks")
        }
    }

    private func visits(_ count: Int) -> String {
        "\(count) gym \(count == 1 ? "visit" : "visits")"
    }
}
