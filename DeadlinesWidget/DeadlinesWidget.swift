import WidgetKit
import SwiftUI

struct DeadlineEntry: TimelineEntry {
    let date: Date
    let items: [Deadline]
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> DeadlineEntry {
        DeadlineEntry(date: Date(), items: DeadlineStore.upcoming(DeadlineStore.bundled()))
    }

    func getSnapshot(in context: Context, completion: @escaping (DeadlineEntry) -> Void) {
        Task {
            let items = await DeadlineStore.fetch()
            completion(DeadlineEntry(date: Date(), items: items))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<DeadlineEntry>) -> Void) {
        Task {
            let fetched = await DeadlineStore.fetch()
            let now = Date()
            var entries: [DeadlineEntry] = []
            // Hourly entries so items drop off and countdowns rebase through the day.
            for hourOffset in 0..<8 {
                guard let entryDate = Calendar.current.date(byAdding: .hour, value: hourOffset, to: now) else { continue }
                entries.append(DeadlineEntry(date: entryDate,
                                             items: DeadlineStore.upcoming(fetched, now: entryDate)))
            }
            if entries.isEmpty {
                entries.append(DeadlineEntry(date: now, items: fetched))
            }
            completion(Timeline(entries: entries, policy: .atEnd))
        }
    }
}

/// Live-updating countdown: a ticking timer inside the final 24 hours,
/// a self-updating relative label before that.
struct CountdownText: View {
    let date: Date

    var body: some View {
        Group {
            if date.timeIntervalSinceNow > 0 && date.timeIntervalSinceNow < 24 * 3600 {
                Text(timerInterval: Date.now...date, countsDown: true, showsHours: true)
            } else if date.timeIntervalSinceNow <= 0 {
                Text("Today")
            } else {
                Text(date, style: .relative)
            }
        }
        .font(.callout)
        .fontWeight(.bold)
        .monospacedDigit()
        .multilineTextAlignment(.trailing)
        .lineLimit(1)
        .frame(width: 124, alignment: .trailing)
    }
}

struct DeadlineRow: View {
    let item: Deadline

    /// SF Symbol for the feed's kind: assignments are documents, exams are
    /// graduation, plain dates (the flight home) are travel.
    private var iconName: String {
        switch item.kind {
        case "Assignment": return "doc.text"
        case "Exam": return "graduationcap"
        case "Date": return "airplane"
        default: return "calendar"
        }
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: iconName)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(width: 20, alignment: .center)
            VStack(alignment: .leading, spacing: 1) {
                Text(item.title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                Text(item.course)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(item.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            CountdownText(date: item.date)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct DeadlinesWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: DeadlineEntry

    private var visibleItems: [Deadline] {
        switch family {
        case .systemSmall:
            return Array(entry.items.prefix(1))
        case .systemMedium:
            return Array(entry.items.prefix(3))
        case .systemLarge:
            return Array(entry.items.prefix(5))
        case .systemExtraLarge, .systemExtraLargePortrait:
            return entry.items
        default:
            return Array(entry.items.prefix(7))
        }
    }

    var body: some View {
        if family == .systemSmall {
            smallBody
        } else if family == .systemExtraLarge {
            wideBody
        } else {
            listBody
        }
    }

    /// Desktop small: just the next deadline and its countdown.
    private var smallBody: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Next deadline")
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.bottom, 6)
            if let item = entry.items.first {
                Text(item.title)
                    .font(.headline)
                    .lineLimit(2)
                Text(item.course)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text(item.date, format: .dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer()
                CountdownText(date: item.date)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            } else {
                Text("Nothing coming up.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
    }

    private var listBody: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Deadlines")
                .font(.headline)
                .padding(.bottom, 14)
            if entry.items.isEmpty {
                Text("Nothing coming up.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                ForEach(visibleItems) { item in
                    DeadlineRow(item: item)
                    if item.id != visibleItems.last?.id {
                        Divider()
                    }
                }
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
    }

    private var firstColumnItems: [Deadline] { Array(visibleItems.prefix(4)) }
    private var secondColumnItems: [Deadline] { Array(visibleItems.dropFirst(4)) }

    /// Desktop extra large (wide): the complete list in two columns, so
    /// the width carries full rows — title, course, date, countdown.
    /// Extra large portrait uses listBody: the same full list, one tall
    /// stacked column.
    private var wideBody: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Deadlines")
                .font(.headline)
                .padding(.bottom, 14)
            if entry.items.isEmpty {
                Text("Nothing coming up.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Spacer()
            } else {
                HStack(alignment: .top, spacing: 16) {
                    wideColumn(items: firstColumnItems)
                    if !secondColumnItems.isEmpty {
                        Divider()
                        wideColumn(items: secondColumnItems)
                    }
                }
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .padding()
    }

    private func wideColumn(items: [Deadline]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(items) { item in
                DeadlineRow(item: item)
                if item.id != items.last?.id {
                    Divider()
                }
            }
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct DeadlinesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "DeadlinesWidget", provider: Provider()) { entry in
            DeadlinesWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    Color(nsColor: .windowBackgroundColor)
                }
        }
        .configurationDisplayName("Deadlines")
        .description("Upcoming assignments, exams and dates, with countdowns.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge, .systemExtraLargePortrait])
    }
}

@main
struct DeadlinesWidgetBundle: WidgetBundle {
    var body: some Widget {
        DeadlinesWidget()
    }
}
