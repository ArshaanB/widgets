import SwiftUI
import WidgetKit

struct WeightGymEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
    /// The file is there but couldn't be read, so "no data" would be wrong.
    var isUnreadable = false
}

struct WeightGymProvider: TimelineProvider {
    func placeholder(in context: Context) -> WeightGymEntry {
        WeightGymEntry(date: .now, snapshot: .sample(now: .now, calendar: .current))
    }

    func getSnapshot(in context: Context, completion: @escaping (WeightGymEntry) -> Void) {
        do {
            let snapshot = try WidgetSnapshot.load()
            // The widget gallery shows made-up numbers until there is real data.
            completion(WeightGymEntry(date: .now, snapshot: context.isPreview && snapshot == nil
                ? .sample(now: .now, calendar: .current) : snapshot))
        } catch {
            completion(WeightGymEntry(date: .now, snapshot: nil, isUnreadable: true))
        }
    }

    /// Fitness Tracker reloads the widget when its data changes. The entries
    /// here only turn the headline and roll the week over: two days of them.
    func getTimeline(in context: Context, completion: @escaping (Timeline<WeightGymEntry>) -> Void) {
        let now = Date.now
        do {
            let snapshot = try WidgetSnapshot.load()
            let dates = [now] + Headline.changes(after: now, count: 12, calendar: .current)
            completion(Timeline(entries: dates.map { WeightGymEntry(date: $0, snapshot: snapshot) },
                                policy: .atEnd))
        } catch {
            completion(Timeline(entries: [WeightGymEntry(date: now, snapshot: nil, isUnreadable: true)],
                                policy: .after(now.addingTimeInterval(15 * 60))))
        }
    }
}

private struct WeightGymEntryView: View {
    @Environment(\.widgetRenderingMode) private var renderingMode
    let entry: WeightGymEntry

    var body: some View {
        WeightGymView(snapshot: entry.snapshot, now: entry.date, calendar: .current,
                      isUnreadable: entry.isUnreadable, fullColor: renderingMode == .fullColor)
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
        // The full-page size exists on iPhone only in the iOS 27 SDK, so builds
        // from an older Xcode leave it out.
        #if compiler(>=6.4)
        if #available(iOS 27.0, *) { return [.systemExtraLargePortrait, .systemLarge] }
        #endif
        return [.systemLarge]
    }
}
