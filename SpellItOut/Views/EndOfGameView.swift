// The sheet shown when a game ends: won or lost, the answer, the stats and "New game".
import SwiftUI

struct EndOfGameView: View {
    let game: Game
    let stats: Stats
    let onNewGame: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    VStack(spacing: 6) {
                        Text(game.status == .won ? winTitle : "Out of guesses")
                            .font(.system(.largeTitle, design: .rounded, weight: .heavy))
                        Text("The word was").foregroundStyle(.secondary)
                        Text(game.answer)
                            .font(.system(.title, design: .rounded, weight: .bold))
                            .foregroundStyle(Theme.correct)
                            .accessibilityLabel(game.answer.lowercased())
                    }
                    StatsSummary(stats: stats,
                                 highlightGuesses: game.status == .won ? game.guesses.count : nil)
                    Button(action: onNewGame) {
                        Text("New game").font(.title3.bold()).frame(maxWidth: .infinity)
                            .frame(minHeight: 44)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.accent)
                    if let shareText = ShareText.make(for: game) {
                        ShareLink(item: shareText) {
                            Label("Share", systemImage: "square.and.arrow.up")
                                .font(.title3.bold()).frame(maxWidth: .infinity)
                                .frame(minHeight: 44)
                        }
                        .buttonStyle(.bordered)
                        .tint(Theme.accent)
                    }
                }
                .padding()
            }
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.large])
    }

    private var winTitle: String {
        switch game.guesses.count {
        case 1: "Unbelievable!"
        case 2: "Brilliant!"
        case 3: "Great!"
        case 4: "Nice one!"
        case 5: "Got it!"
        default: "Phew!"
        }
    }
}
