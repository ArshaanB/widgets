import SwiftUI
import WidgetKit

struct WeightGymEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
}

struct WeightGymProvider: TimelineProvider {
    func placeholder(in context: Context) -> WeightGymEntry {
        WeightGymEntry(date: .now, snapshot: .sample(now: .now, calendar: .current))
    }

    func getSnapshot(in context: Context, completion: @escaping (WeightGymEntry) -> Void) {
        let snapshot = WidgetSnapshot.load()
        // The widget gallery shows made-up numbers until there is real data.
        completion(WeightGymEntry(date: .now, snapshot: context.isPreview && snapshot == nil
            ? .sample(now: .now, calendar: .current) : snapshot))
    }

    /// Fitness Tracker reloads the widget when its data changes. The entries
    /// here only turn the headline and roll the week over: two days of them.
    func getTimeline(in context: Context, completion: @escaping (Timeline<WeightGymEntry>) -> Void) {
        let snapshot = WidgetSnapshot.load()
        let now = Date.now
        let dates = [now] + Headline.changes(after: now, count: 12, calendar: .current)
        completion(Timeline(entries: dates.map { WeightGymEntry(date: $0, snapshot: snapshot) },
                            policy: .atEnd))
    }
}

private struct WeightGymEntryView: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: WeightGymEntry

    var body: some View {
        WeightGymView(snapshot: entry.snapshot, now: entry.date, calendar: .current,
                      fullColor: renderingMode == .fullColor)
            .containerBackground(Palette.ground, for: .widget)
    }
}

public struct WeightGymWidget: Widget {
    public static let kind = "WeightGymWidget"

    public init() {}

    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: WeightGymProvider()) { entry in
            WeightGymEntryView(entry: entry)
        }
        .configurationDisplayName("Weight and gym")
        .description("Your current weight and your gym visits.")
        .supportedFamilies(Self.families)
        .contentMarginsDisabled()
    }

    private static var families: [WidgetFamily] {
        if #available(iOS 27.0, *) { return [.systemExtraLargePortrait, .systemLarge] }
        return [.systemLarge]
    }
}
