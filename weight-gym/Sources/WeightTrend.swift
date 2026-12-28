import Foundation

/// What the top half shows: the latest weight, and the last 90 days of
/// weigh-ins in the display unit.
struct WeightTrend {
    struct Point: Equatable {
        let date: Date
        let value: Double
    }

    let points: [Point]
    let unit: String
    private let now: Date
    private let calendar: Calendar

    init(_ weights: [WidgetSnapshot.BodyWeight], unit: String, now: Date, calendar: Calendar) {
        let isMetric = unit == "kg"
        // The same words as in Fitness Tracker.
        self.unit = isMetric ? "kg" : "lbs"
        self.now = now
        self.calendar = calendar
        var all = weights.filter { $0.measuredAt <= now }
            .map { Point(date: $0.measuredAt, value: isMetric ? $0.pounds * 0.45359237 : $0.pounds) }
        // One point a day, the latest: two on one day would draw a step.
        all = all.indices.filter {
            $0 == all.count - 1 || !calendar.isDate(all[$0].date, inSameDayAs: all[$0 + 1].date)
        }.map { all[$0] }
        let start = calendar.date(byAdding: .day, value: -90, to: now) ?? now
        let recent = all.filter { $0.date >= start }
        points = recent.isEmpty ? Array(all.suffix(1)) : Self.thinned(recent)
    }

    var latest: Point? { points.last }

    /// At most 24 points, always with the first and the last.
    private static func thinned(_ points: [Point], to limit: Int = 24) -> [Point] {
        guard points.count > limit else { return points }
        let step = Double(points.count - 1) / Double(limit - 1)
        return (0..<limit).map { points[Int((Double($0) * step).rounded())] }
    }

    static func format(_ value: Double) -> String {
        let rounded = (value * 10).rounded() / 10
        return rounded == rounded.rounded() ? String(format: "%.0f", rounded) : String(format: "%.1f", rounded)
    }

    func day(_ date: Date) -> String {
        var style = Date.FormatStyle.dateTime.month(.abbreviated).day()
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        style.locale = Locale(identifier: "en_US")
        return date.formatted(style)
    }

    var detail: String {
        guard let first = points.first, let last = points.last else {
            return "Log your weight in Fitness Tracker"
        }
        let age = calendar.dateComponents([.day], from: last.date, to: now).day ?? 0
        if points.count == 1 || age > 14 { return "Last weighed \(day(last.date))" }
        // The shown numbers have to add up, so compare them as shown.
        let change = ((last.value * 10).rounded() - (first.value * 10).rounded()) / 10
        if change == 0 { return "No change since \(day(first.date))" }
        return "\(change < 0 ? "Down" : "Up") \(Self.format(abs(change))) \(unit) since \(day(first.date))"
    }

    /// Points as fractions: x is time, y is 0 at the highest weight and 1 at
    /// the lowest. Under 3 lb of range is drawn flatter, not stretched to fill.
    var fractions: [(x: Double, y: Double)] {
        guard let first = points.first, let last = points.last,
              let low = points.map(\.value).min(), let high = points.map(\.value).max() else { return [] }
        let span = last.date.timeIntervalSince(first.date)
        guard points.count > 1, span > 0 else { return [(0, 0.5), (1, 0.5)] }
        let range = max(high - low, unit == "kg" ? 1.4 : 3)
        let top = (high + low) / 2 + range / 2
        return points.map { ($0.date.timeIntervalSince(first.date) / span, (top - $0.value) / range) }
    }
}
