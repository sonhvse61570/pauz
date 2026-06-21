import WidgetKit
import SwiftUI

// The app writes to its flavor's App Group (see Env.appGroupId). iOS flavors
// are not wired through xcconfig here, so instead of resolving one group id at
// build time the widget scans all known groups and uses whichever the running
// app actually wrote to — only the installed flavor populates its own group.
private let appGroupCandidates = [
    "group.app.pauz.dev",
    "group.app.pauz.qc",
    "group.app.pauz",
]

struct PauzEntry: TimelineEntry {
    let date: Date
    let task: String?
    let nextStep: String?
    let snapshotId: String?
}

struct PauzProvider: TimelineProvider {
    func placeholder(in context: Context) -> PauzEntry {
        PauzEntry(date: Date(), task: nil, nextStep: nil, snapshotId: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (PauzEntry) -> Void) {
        completion(readEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PauzEntry>) -> Void) {
        completion(Timeline(entries: [readEntry()], policy: .never))
    }

    private func readEntry() -> PauzEntry {
        for group in appGroupCandidates {
            guard let defaults = UserDefaults(suiteName: group) else { continue }
            func nonEmpty(_ key: String) -> String? {
                let value = defaults.string(forKey: key)
                return (value?.isEmpty == false) ? value : nil
            }
            if let task = nonEmpty("task") {
                return PauzEntry(
                    date: Date(),
                    task: task,
                    nextStep: nonEmpty("nextStep"),
                    snapshotId: nonEmpty("snapshotId")
                )
            }
        }
        return PauzEntry(date: Date(), task: nil, nextStep: nil, snapshotId: nil)
    }
}

struct PauzWidgetEntryView: View {
    @Environment(\.widgetFamily) var family
    var entry: PauzProvider.Entry

    private var deepLink: URL? {
        guard let id = entry.snapshotId else { return nil }
        return URL(string: "pauz://snapshot/\(id)")
    }

    var body: some View {
        switch family {
        case .accessoryRectangular:
            rectangular
        default:
            small
        }
    }

    @ViewBuilder private var rectangular: some View {
        if let task = entry.task {
            VStack(alignment: .leading, spacing: 1) {
                Text(task).font(.headline).lineLimit(1)
                if let next = entry.nextStep {
                    Text(next).font(.caption2).lineLimit(1)
                }
            }
            .widgetURL(deepLink)
        } else {
            Text("Pauz").font(.headline)
        }
    }

    @ViewBuilder private var small: some View {
        if let task = entry.task {
            VStack(alignment: .leading, spacing: 6) {
                Text("NOW").font(.caption2).foregroundColor(.secondary)
                Text(task).font(.headline).lineLimit(2)
                if let next = entry.nextStep {
                    Text(next).font(.footnote).foregroundColor(.secondary).lineLimit(3)
                }
                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding()
            .widgetURL(deepLink)
        } else {
            VStack {
                Text("Pauz").font(.headline)
                Text("No active context").font(.caption).foregroundColor(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding()
        }
    }
}

struct PauzWidget: Widget {
    let kind = "PauzWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PauzProvider()) { entry in
            if #available(iOS 17.0, *) {
                PauzWidgetEntryView(entry: entry)
                    .containerBackground(.fill.tertiary, for: .widget)
            } else {
                PauzWidgetEntryView(entry: entry)
                    .padding()
                    .background(Color(.systemBackground))
            }
        }
        .configurationDisplayName("Pauz")
        .description("Resume your latest context.")
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}
