// The home-screen widget: the current winning streak and games played today. A tap opens
// Guess the Word. It only reads the small summary the app saves, never the saved games.
import os
import SwiftUI
import WidgetKit

@main
struct SpellItOutWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetLink.kind, provider: SummaryProvider()) { entry in
            SummaryView(entry: entry)
        }
        .configurationDisplayName("Winning streak")
        .description("Your streak and games played today. Tap to play.")
        .supportedFamilies([.systemSmall])
    }
}

struct SummaryEntry: TimelineEntry {
    let date: Date
    /// Nil until a game has been opened in the app.
    let summary: WidgetSummary?
}

struct SummaryProvider: TimelineProvider {
    private static let log = Logger(subsystem: "com.mahoney.mywordgames.widget", category: "widget")

    func placeholder(in context: Context) -> SummaryEntry {
        SummaryEntry(date: .now, summary: WidgetSummary())
    }

    func getSnapshot(in context: Context, completion: @escaping (SummaryEntry) -> Void) {
        completion(SummaryEntry(date: .now, summary: loadSummary()))
    }

    /// One entry for now and one for midnight, when the day's count goes back to 0.
    /// The app asks for a new timeline after each game.
    func getTimeline(in context: Context, completion: @escaping (Timeline<SummaryEntry>) -> Void) {
        let now = Date.now
        let summary = loadSummary()
        var entries = [SummaryEntry(date: now, summary: summary)]
        let today = Calendar.current.startOfDay(for: now)
        if let midnight = Calendar.current.date(byAdding: .day, value: 1, to: today) {
            entries.append(SummaryEntry(date: midnight, summary: summary))
        }
        completion(Timeline(entries: entries, policy: .never))
    }

    /// If the numbers can't be read, the widget shows its "Play" face instead of wrong numbers.
    private func loadSummary() -> WidgetSummary? {
        do {
            return try WidgetSummaryStore().load()
        } catch {
            Self.log.error("Couldn't read the summary: \(String(describing: error))")
            return nil
        }
    }
}

struct SummaryView: View {
    let entry: SummaryEntry
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        Group {
            if let summary = entry.summary { numbers(summary) } else { play }
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(for: .widget) {
            Rectangle().fill(Theme.accent.gradient)
                .overlay(.black.opacity(colorScheme == .dark ? 0.35 : 0))
        }
        .widgetURL(WidgetLink.play)
    }

    private func numbers(_ summary: WidgetSummary) -> some View {
        let today = summary.gamesToday(at: entry.date)
        return VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill").font(.title2)
                Text("\(summary.streak)")
                    .font(.system(size: 48, weight: .heavy, design: .rounded))
            }
            Text("Win streak").font(.headline)
            Text("\(summary.letters) letters").font(.caption)
            Spacer(minLength: 4)
            Text("\(today) played today").font(.subheadline.weight(.semibold))
        }
        .lineLimit(1)
        .minimumScaleFactor(0.6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("""
            My Word Games. Win streak \(summary.streak), \(summary.letters) letters. \
            \(today) played today.
            """)
    }

    private var play: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: "play.fill").font(.largeTitle).accessibilityHidden(true)
            Text("Play My Word Games").font(.system(.title3, design: .rounded, weight: .heavy))
        }
    }
}

#Preview(as: .systemSmall) {
    SpellItOutWidget()
} timeline: {
    SummaryEntry(date: .now, summary: WidgetSummary(streak: 12, letters: 5))
    SummaryEntry(date: .now, summary: nil)
}
