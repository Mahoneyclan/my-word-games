// The Change a Word play screen: the starting word, each word made so far, the word to reach,
// and a keyboard. Tap a letter of the current word, then the letter to change it to.
import SwiftUI

struct ChangeAWordScreen: View {
    let session: ChangeAWordSession
    let puzzle: ChangeAWordPuzzle
    let onShowGames: () -> Void

    /// Which letter of the current word will change.
    @State private var selected: Int?
    @State private var message: String?
    @State private var showingStats = false
    @State private var showingSettings = false
    @State private var confirmingNewPuzzle = false
    @State private var confettiBurst = 0
    @State private var missCount = 0

    private var words: [String] { [puzzle.start] + puzzle.steps }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                Text(summary).font(.headline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                ladder.messageBanner($message)
                if !puzzle.isFinished {
                    HStack(spacing: 12) {
                        Text("Reach").font(.headline)
                        wordRow(puzzle.target, row: 0, isCurrent: false, showsMatches: false)
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Reach \(puzzle.target.lowercased())")
                    HStack {
                        Button("Undo", systemImage: "arrow.uturn.backward") {
                            selected = nil
                            session.undo()
                        }
                        .disabled(!puzzle.hasProgress)
                        Button("Hint", systemImage: "lightbulb", action: hint)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    KeyboardView(marks: [:], onLetter: change)
                } else {
                    NewPuzzleButton(action: startNewPuzzle).padding(.horizontal, 10)
                }
            }
            .padding(.horizontal, 6)
            .padding(.bottom, 8)
            .navigationTitle("Change a Word")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                GameTitle(name: "Change a Word")
                GameToolbar(newTitle: "New puzzle", onShowGames: onShowGames, onNew: {
                    if session.newPuzzleLosesProgress { confirmingNewPuzzle = true } else { startNewPuzzle() }
                }, onStats: { showingStats = true }, onSettings: { showingSettings = true })
            }
            .overlay { ConfettiView(burst: confettiBurst).allowsHitTesting(false) }
        }
        .sensoryFeedback(.success, trigger: confettiBurst)
        .sensoryFeedback(.impact(weight: .light), trigger: puzzle.steps.count)
        .sensoryFeedback(.error, trigger: missCount)
        .newPuzzleConfirmation(isPresented: $confirmingNewPuzzle, onConfirm: startNewPuzzle)
        .sheet(isPresented: $showingStats) {
            let stats = session.progress.stats
            NumbersStatsView(title: "Change a Word stats", numbers: [
                (stats.puzzlesFinished, "Puzzles finished"), (stats.fewestSteps, "In the fewest steps"),
            ])
        }
        .sheet(isPresented: $showingSettings) { SettingsView() }
        .onChange(of: puzzle.start) { selected = nil }
    }

    private var summary: String {
        let count = puzzle.steps.count
        guard puzzle.isFinished else {
            return "Change one letter at a time. It can be done in \(puzzle.fewest) steps."
        }
        return count <= puzzle.fewest ? "Done in \(count) steps. You can't do much better!"
            : "Done in \(count) steps. It can be done in \(puzzle.fewest)."
    }

    private var ladder: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: 8) {
                    ForEach(Array(words.enumerated()), id: \.offset) { index, word in
                        wordRow(word, row: index + 1, isCurrent: index == words.count - 1 && !puzzle.isFinished)
                            .modifier(ShakeEffect(shakes: index == words.count - 1 ? missCount : 0))
                            .id(index)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
            }
            .scrollBounceBehavior(.basedOnSize)
            .onChange(of: words.count) { withAnimation { proxy.scrollTo(words.count - 1, anchor: .bottom) } }
        }
    }

    /// A row of tiles. Letters already matching the word to reach are marked as in the right place.
    private func wordRow(_ word: String, row: Int, isCurrent: Bool, showsMatches: Bool = true) -> some View {
        HStack(spacing: 6) {
            ForEach(Array(zip(word, puzzle.target).enumerated()), id: \.offset) { index, pair in
                let tile = TileView(letter: pair.0, mark: showsMatches && pair.0 == pair.1 ? .correct : nil,
                                    isSelected: isCurrent && selected == index, flipDelay: 0,
                                    row: row, column: index + 1)
                    .frame(width: 48, height: 48)
                if isCurrent {
                    tile.contentShape(Rectangle())
                        .onTapGesture { selected = index }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityHint("Selects this letter so you can change it")
                        .accessibilityAction { selected = index }
                } else {
                    tile
                }
            }
        }
    }

    private func startNewPuzzle() {
        Task { await session.startNewPuzzle() }
    }

    private func change(to letter: Character) {
        guard let index = selected else {
            message = "Tap the letter you want to change first"
            return
        }
        guard Array(puzzle.current)[index] != letter, let outcome = session.change(index, to: letter) else { return }
        message = outcome.message
        guard outcome == .moved else {
            withAnimation(.linear(duration: 0.4)) { missCount += 1 }
            return
        }
        selected = nil
        let finished = session.puzzle?.isFinished == true
        if finished { confettiBurst += 1 }
        AccessibilityNotification.Announcement(finished ? "You reached \(puzzle.target.lowercased())!"
                                               : session.puzzle?.current.lowercased() ?? "").post()
    }

    private func hint() {
        Task {
            let word = await session.suggestion()
            message = word.map { "Try \($0)" } ?? "No way on from here. Undo a step."
        }
    }
}
