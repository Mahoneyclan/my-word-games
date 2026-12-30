// The Find a Word play screen: the theme, the letter grid, the words to find (ticked off as
// they're found) and, once finished, a "New puzzle" button.
import SwiftUI

struct FindAWordScreen: View {
    let session: FindAWordSession
    let puzzle: FindAWordPuzzle
    let onShowGames: () -> Void
    @Binding var savedSize: String

    @State private var showingStats = false
    @State private var showingSettings = false
    @State private var confirmingNewPuzzle = false
    @State private var confettiBurst = 0
    @State private var foundCount = 0
    @State private var missCount = 0
    /// Room for a word and its circle at the player's text size.
    @ScaledMetric(relativeTo: .subheadline) private var wordWidth = 110

    var body: some View {
        NavigationStack {
            // Only the word list scrolls: a scrolling grid would steal up-and-down drags.
            VStack(spacing: 16) {
                VStack(spacing: 2) {
                    Text(puzzle.themeName)
                        .font(.system(.title, design: .rounded, weight: .heavy))
                        .foregroundStyle(Theme.accent)
                        .lineLimit(1).minimumScaleFactor(0.5)
                        .accessibilityAddTraits(.isHeader)
                    Text(puzzle.isFinished ? "You found them all!"
                         : "\(puzzle.found.count) of \(puzzle.hidden.count) found")
                        .font(.headline).foregroundStyle(.secondary)
                }
                LetterGridView(puzzle: puzzle, onPick: pick)
                    .modifier(ShakeEffect(shakes: missCount))
                    .layoutPriority(1)
                if puzzle.isFinished {
                    NewPuzzleButton(action: startNewPuzzle)
                }
                ScrollView { wordList }
                    .scrollBounceBehavior(.basedOnSize)
            }
            .padding(.horizontal, 12)
            .navigationTitle("Find a Word")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .overlay { ConfettiView(burst: confettiBurst).allowsHitTesting(false) }
        }
        .sensoryFeedback(.success, trigger: confettiBurst)
        .sensoryFeedback(.impact(weight: .light), trigger: foundCount)
        .newPuzzleConfirmation(isPresented: $confirmingNewPuzzle, onConfirm: startNewPuzzle)
        .sheet(isPresented: $showingStats) {
            let stats = session.progress.stats
            NumbersStatsView(title: "\(session.size.name) puzzle stats", numbers: [
                (stats.puzzlesFinished, "Puzzles finished"), (stats.wordsFound, "Words found"),
            ])
        }
        .sheet(isPresented: $showingSettings) { SettingsView() }
    }

    private var wordList: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: wordWidth), alignment: .leading)],
                  alignment: .leading, spacing: 8) {
            ForEach(puzzle.hidden, id: \.word) { hidden in
                let isFound = puzzle.found.contains(hidden.word)
                Label {
                    Text(hidden.word).strikethrough(isFound).lineLimit(1).minimumScaleFactor(0.6)
                } icon: {
                    Image(systemName: isFound ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isFound ? Theme.correct : .secondary)
                }
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .foregroundStyle(isFound ? .secondary : .primary)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(hidden.word.lowercased()), \(isFound ? "found" : "not found yet")")
            }
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Menu {
                Picker("Puzzle size", selection: sizeBinding) {
                    ForEach(PuzzleSize.allCases, id: \.self) { Text($0.name).tag($0) }
                }
            } label: {
                ToolbarMenuLabel(text: session.size.name)
            }
        }
        GameToolbar(newTitle: "New puzzle", onShowGames: onShowGames, onNew: {
            if session.newPuzzleLosesProgress { confirmingNewPuzzle = true } else { startNewPuzzle() }
        }, onStats: { showingStats = true }, onSettings: { showingSettings = true })
    }

    private var sizeBinding: Binding<PuzzleSize> {
        Binding(get: { session.size }, set: { newSize in
            savedSize = newSize.rawValue
            Task { await session.open(newSize) }
        })
    }

    private func startNewPuzzle() {
        Task { await session.startNewPuzzle() }
    }

    private func pick(_ cells: [GridCell]) {
        guard let word = session.select(cells) else {
            withAnimation(.linear(duration: 0.3)) { missCount += 1 }
            AccessibilityNotification.Announcement("No new word there").post()
            return
        }
        foundCount += 1
        let finished = session.puzzle?.isFinished == true
        if finished { confettiBurst += 1 }
        AccessibilityNotification.Announcement(
            finished ? "Found \(word.lowercased()). You found them all!" : "Found \(word.lowercased())").post()
    }
}

/// The toolbar's middle menu (word length or puzzle size): its text with a small arrow.
struct ToolbarMenuLabel: View {
    let text: String

    var body: some View {
        HStack(spacing: 4) {
            Text(text).fontWeight(.semibold)
            Image(systemName: "chevron.down").font(.caption2.bold()).accessibilityHidden(true)
        }
        .frame(minHeight: 44)
    }
}
