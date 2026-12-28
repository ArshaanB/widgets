import SwiftUI
import WidgetKit

enum Palette {
    static let ground = Color(hex: 0x16181D)
    static let ink = Color(hex: 0xF4F5F7)
    static let secondary = Color(hex: 0xA6ACB8)
    static let sky = LinearGradient(colors: [Color(hex: 0x0A4FE6), Color(hex: 0x2E86FF)],
                                    startPoint: .top, endPoint: .bottom)
    static let ridge = Color(hex: 0x8FC7FF)
}

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16 & 0xFF) / 255, green: Double(hex >> 8 & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

/// Weight on the top half, gym visits on the bottom half. Drawn on a canvas
/// 342 points wide and scaled, so every iPhone shows the same picture.
struct WeightGymView: View {
    let snapshot: WidgetSnapshot?
    let now: Date
    let calendar: Calendar
    var isUnreadable = false
    var fullColor = true

    var body: some View {
        GeometryReader { proxy in
            let isCompact = proxy.size.height < proxy.size.width * 1.3
            let design = CGSize(width: 342, height: isCompact ? 358 : 554)
            let scale = min(proxy.size.width / design.width, proxy.size.height / design.height)
            if scale > 0 {
                let size = CGSize(width: proxy.size.width / scale, height: proxy.size.height / scale)
                content(size, isCompact: isCompact)
                    .frame(width: size.width, height: size.height, alignment: .topLeading)
                    .scaleEffect(scale, anchor: .topLeading)
            }
        }
    }

    private func content(_ size: CGSize, isCompact: Bool) -> some View {
        let trend = WeightTrend(snapshot?.bodyWeights ?? [], unit: snapshot?.unit ?? "lbs",
                                now: now, calendar: calendar)
        let stats = GymStats(workoutDates: snapshot?.workoutDates ?? [],
                             goal: snapshot?.weeklyGoal ?? 3, now: now, calendar: calendar)
        let words = isUnreadable ? nil : headline(stats).words(stats)
        let plateHeight: CGFloat = isCompact ? 52 : 100
        return ZStack(alignment: .topLeading) {
            top(trend, size: size, isCompact: isCompact)
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Text(words?.number ?? "–").font(.system(size: isCompact ? 44 : 72, weight: .bold))
                        .tracking(isCompact ? -1 : -2.5)
                        .widgetAccentable()
                    Text(words?.unit ?? "gym visits").font(.system(size: isCompact ? 20 : 26, weight: .semibold))
                }
                .lineLimit(1)
                .foregroundStyle(Palette.ink)
                .frame(height: isCompact ? 46 : 70, alignment: .bottom)
                if !isCompact {
                    Text(words?.detail ?? "Open the app to update").font(.system(size: 15)).foregroundStyle(Palette.secondary)
                        .lineLimit(1)
                        .padding(.top, 6)
                }
            }
            .padding(.horizontal, 20)
            .frame(width: size.width, height: size.height - plateHeight - Barbell.labelHeight
                   - (isCompact ? 26 : 36), alignment: .bottomLeading)
            .accessibilityElement(children: .combine)
            Barbell(groups: isUnreadable ? nil : stats.plates, calendar: calendar, monthName: monthName,
                    width: size.width, plateHeight: plateHeight, fullColor: fullColor)
                .offset(y: size.height - plateHeight - Barbell.labelHeight - (isCompact ? 12 : 16))
        }
    }

    /// With no visits at all, a streak or an average of 0 says little.
    private func headline(_ stats: GymStats) -> Headline {
        (snapshot?.workoutDates ?? []).isEmpty ? .thisWeek : Headline.at(now, calendar: calendar)
    }

    private var monthName: String {
        var style = Date.FormatStyle.dateTime.month(.abbreviated)
        style.calendar = calendar
        style.timeZone = calendar.timeZone
        style.locale = Locale(identifier: "en_US")
        return now.formatted(style)
    }

    @ViewBuilder
    private func top(_ trend: WeightTrend, size: CGSize, isCompact: Bool) -> some View {
        let highest: CGFloat = isCompact ? 136 : 172
        let drop: CGFloat = isCompact ? 40 : 74
        let bottom = highest + drop + 24
        let flat = [(x: 0.0, y: 0.5), (x: 1.0, y: 0.5)]
        let fractions = trend.points.isEmpty ? flat : trend.fractions
        let curve = TrendCurve(fractions.map {
            CGPoint(x: $0.x * (size.width - (trend.points.isEmpty ? 0 : 30)), y: highest + $0.y * drop)
        })
        if fullColor {
            // iOS draws the container background lighter than its color, so cover it.
            Rectangle().fill(Palette.ground).frame(width: size.width, height: size.height)
            Rectangle().fill(Palette.sky).frame(width: size.width, height: bottom)
            curve.ground(offset: -30, width: size.width, bottom: bottom).fill(Palette.ridge.opacity(0.12))
            curve.ground(offset: -15, width: size.width, bottom: bottom).fill(Palette.ridge.opacity(0.16))
            curve.ground(width: size.width, bottom: bottom + 1).fill(Palette.ground)
        }
        curve.line().stroke(.white, style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            .widgetAccentable()
        if let end = curve.points.last, !trend.points.isEmpty {
            ZStack {
                Circle().fill(.white.opacity(0.25)).frame(width: 30, height: 30)
                Circle().fill(.white).frame(width: 16, height: 16)
                if fullColor { Circle().fill(Color(hex: 0x0A4FE6)).frame(width: 8, height: 8) }
            }
            .offset(x: end.x - 15, y: end.y - 15)
        }
        VStack(alignment: .leading, spacing: 0) {
            Text("Weight").font(.system(size: 17, weight: .semibold))
            HStack(alignment: .firstTextBaseline, spacing: 7) {
                Text(trend.latest.map { WeightTrend.format($0.value) } ?? (isUnreadable ? "–" : "No data"))
                    .font(.system(size: isCompact ? 56 : 80, weight: .heavy))
                    .tracking(isCompact ? -2 : -3)
                    .minimumScaleFactor(0.5)
                    .privacySensitive()
                    .widgetAccentable()
                if trend.latest != nil {
                    Text(trend.unit).font(.system(size: isCompact ? 22 : 28, weight: .semibold))
                        .opacity(0.85)
                }
            }
            .frame(height: isCompact ? 58 : 82)
            Text(isUnreadable ? "Open the app to update" : trend.detail).font(.system(size: 15, weight: .medium)).privacySensitive()
        }
        .lineLimit(1)
        .foregroundStyle(.white)
        .padding(.leading, 20)
        .padding(.top, isCompact ? 16 : 20)
        .accessibilityElement(children: .combine)
        // Under the lowest part of the line that the label spans, if that
        // leaves enough room above the headline.
        let floor = curve.lowest(upTo: 80) ?? highest
        if !isCompact, floor < 215, trend.points.count > 1, let first = trend.points.first {
            VStack(alignment: .leading, spacing: 1) {
                Text(WeightTrend.format(first.value)).font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Palette.ink)
                    .privacySensitive()
                Text(trend.day(first.date)).font(.system(size: 13)).foregroundStyle(Palette.secondary)
            }
            .offset(x: 20, y: floor + 14)
            .accessibilityHidden(true)
        }
    }
}
