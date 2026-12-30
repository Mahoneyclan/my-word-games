// The games menu: one colourful card per game. A new game is added to `WordGame`.
import SwiftUI

enum WordGame: CaseIterable {
    case findAWord, makeAWord, changeAWord, guessTheWord

    var name: String {
        switch self {
        case .guessTheWord: "Guess the Word"
        case .findAWord: "Find a Word"
        case .makeAWord: "Make a Word"
        case .changeAWord: "Change a Word"
        }
    }

    var summary: String {
        switch self {
        case .guessTheWord: "Work out the hidden word in six guesses."
        case .findAWord: "Spot the words hidden in the letters."
        case .makeAWord: "Make words from six jumbled letters."
        case .changeAWord: "Turn one word into another, a letter at a time."
        }
    }

    var symbol: String {
        switch self {
        case .guessTheWord: "questionmark.square.fill"
        case .findAWord: "magnifyingglass"
        case .makeAWord: "shuffle"
        case .changeAWord: "arrow.up.arrow.down"
        }
    }

    var colour: Color {
        switch self {
        case .guessTheWord: Theme.accent
        case .findAWord: Theme.correct
        case .makeAWord: Theme.present
        case .changeAWord: Theme.ladder
        }
    }
}

struct GamesMenuView: View {
    let onOpen: (WordGame) -> Void
    @State private var showingSettings = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    ForEach(WordGame.allCases, id: \.self) { game in
                        Button { onOpen(game) } label: { card(game) }
                            .buttonStyle(.plain)
                    }
                }
                .padding()
            }
            .navigationTitle("My Word Games")
            // The big title doesn't fit a small iPhone at very large text sizes.
            .navigationBarTitleDisplayMode(textSize.isAccessibilitySize ? .inline : .large)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Settings", systemImage: "gearshape.fill") { showingSettings = true }
                }
            }
            .sheet(isPresented: $showingSettings) { SettingsView() }
        }
    }

    private func card(_ game: WordGame) -> some View {
        HStack(spacing: 16) {
            Image(systemName: game.symbol)
                .font(.system(size: 40, weight: .bold))
                .frame(width: 56)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 4) {
                Text(game.name).font(.system(.title2, design: .rounded, weight: .heavy))
                Text(game.summary).font(.callout.weight(.medium)).multilineTextAlignment(.leading)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, minHeight: 110)
        .background(game.colour.gradient, in: RoundedRectangle(cornerRadius: 24))
        .contentShape(RoundedRectangle(cornerRadius: 24))
        .accessibilityElement(children: .combine)
    }
}
