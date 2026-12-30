// Stats for one word length: games played, win %, streaks and a bar chart of how many
// guesses each win took. Used on its own (from the toolbar) and in the end-of-game sheet.
import Charts
import SwiftUI

struct StatsSummary: View {
    let stats: Stats
    /// Highlights the bar for this many guesses (the game just won), if any.
    var highlightGuesses: Int?

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                StatNumber(value: stats.played, label: "Played")
                StatNumber(value: stats.winPercent, label: "Win %")
                StatNumber(value: stats.currentStreak, label: "Streak")
                StatNumber(value: stats.bestStreak, label: "Best streak")
            }
            if stats.wins == 0 {
                Text("Win a game to see how many guesses your wins take.")
                    .font(.callout).foregroundStyle(.secondary).multilineTextAlignment(.center)
            } else {
                chart
            }
        }
    }

    private var chart: some View {
        Chart(Array(stats.winsByGuessCount.enumerated()), id: \.offset) { index, count in
            BarMark(x: .value("Wins", count), y: .value("Guesses", "\(index + 1)"))
                .foregroundStyle(index + 1 == highlightGuesses ? Theme.correct : Theme.accent)
                .annotation(position: .trailing) { Text("\(count)").font(.caption.bold()) }
        }
        .chartXAxis(.hidden)
        .chartYAxisLabel("Guesses")
        .frame(height: 200)
        .accessibilityLabel("Wins by number of guesses")
    }
}

/// One big number with its label underneath.
struct StatNumber: View {
    let value: Int
    let label: String

    var body: some View {
        VStack {
            Text("\(value)").font(.system(.title, design: .rounded, weight: .bold))
            Text(label).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }
}

struct StatsView: View {
    let length: WordLength
    let stats: Stats
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                StatsSummary(stats: stats).padding()
            }
            .navigationTitle("\(length.rawValue)-letter stats")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium, .large])
    }
}
