// The Make a Word play screen: the words to find, the word being made, and the six letters.
import SwiftUI

struct MakeAWordScreen: View {
    let session: MakeAWordSession
    let puzzle: MakeAWordPuzzle
    let onShowGames: () -> Void

    /// Which of the six letters have been picked, in order.
    @State private var picked: [Int] = []
    @State private var message: String?
    @State private var showingStats = false
    @State private var showingSettings = false
    @State private var confirmingNewPuzzle = false
    @State private var confettiBurst = 0
    @State private var foundCount = 0
    @State private var missCount = 0
    /// Room for a six-letter word at the player's text size.
    @ScaledMetric(relativeTo: .title3) private var wordWidth = 76

    private var letters: [Character] { Array(puzzle.letters) }
    private var word: String { String(picked.map { letters[$0] }) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text(puzzle.isFinished ? "You found them all!"
                     : "\(puzzle.found.count) of \(puzzle.targets.count) found")
                    .font(.headline).foregroundStyle(.secondary)
                ScrollView { wordList }
                    .scrollBounceBehavior(.basedOnSize)
                    .messageBanner($message)
                // The controls get the height they need first; the word list scrolls in what's left.
                Group {
                    if puzzle.isFinished { NewPuzzleButton(action: startNewPuzzle) } else { controls }
                }
                .layoutPriority(1)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
            .navigationTitle("Make a Word")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                GameTitle(name: "Make a Word")
                GameToolbar(newTitle: "New puzzle", onShowGames: onShowGames, onNew: {
                    if session.newPuzzleLosesProgress { confirmingNewPuzzle = true } else { startNewPuzzle() }
                }, onStats: { showingStats = true }, onSettings: { showingSettings = true })
            }
            .overlay { ConfettiView(burst: confettiBurst).allowsHitTesting(false) }
        }
        .sensoryFeedback(.success, trigger: confettiBurst)
        .sensoryFeedback(.impact(weight: .light), trigger: foundCount)
        .sensoryFeedback(.error, trigger: missCount)
        .newPuzzleConfirmation(isPresented: $confirmingNewPuzzle, onConfirm: startNewPuzzle)
        .sheet(isPresented: $showingStats) {
            let stats = session.progress.stats
            NumbersStatsView(title: "Make a Word stats", numbers: [
                (stats.puzzlesFinished, "Puzzles finished"), (stats.wordsFound, "Words found"),
                (stats.bonusWords, "Bonus words"),
            ])
        }
        .sheet(isPresented: $showingSettings) { SettingsView() }
        .onChange(of: puzzle.targets) { picked = [] }
    }

    private var wordList: some View {
        VStack(alignment: .leading, spacing: 16) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: max(100, wordWidth)), alignment: .leading)],
                      alignment: .leading, spacing: 10) {
                ForEach(puzzle.targets, id: \.self) { target in
                    let isFound = puzzle.found.contains(target)
                    Text(puzzle.shown(target))
                        .font(.system(.title3, design: .monospaced, weight: .bold))
                        .foregroundStyle(isFound ? Theme.correct : .secondary)
                        .accessibilityLabel(spoken(target, isFound: isFound))
                }
            }
            if !puzzle.bonus.isEmpty {
                Text("Bonus words: \(puzzle.bonus.joined(separator: ", "))")
                    .font(.subheadline).foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var controls: some View {
        VStack(spacing: 14) {
            Text(word.isEmpty ? "Tap letters to make a word" : word)
                .font(word.isEmpty ? .body : .system(.title, design: .rounded, weight: .heavy))
                .foregroundStyle(word.isEmpty ? .secondary : .primary)
                .multilineTextAlignment(.center)
                .frame(minHeight: 44)
                .modifier(ShakeEffect(shakes: missCount))
            HStack(spacing: 8) {
                ForEach(letters.indices, id: \.self) { letterButton($0) }
            }
            ViewThatFits(in: .horizontal) {
                helpButtons
                helpButtons.font(.subheadline)
                helpButtons.labelStyle(.iconOnly)  // very large text; VoiceOver still reads the names
            }
            Button(action: submit) {
                Text("Enter").font(.title3.bold()).frame(maxWidth: .infinity).frame(minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .disabled(picked.isEmpty)
        }
    }

    private var helpButtons: some View {
        HStack {
            Button("Shuffle", systemImage: "shuffle") {
                picked = []
                session.shuffle()
            }
            Button("Hint", systemImage: "lightbulb") {
                if !session.hint() { message = "No more hints for this puzzle" }
            }
            Button("Delete", systemImage: "delete.left") { _ = picked.popLast() }
                .disabled(picked.isEmpty)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
        .lineLimit(1)
    }

    private func letterButton(_ index: Int) -> some View {
        let isPicked = picked.contains(index)
        return Button { picked.append(index) } label: {
            Text(String(letters[index]))
                .font(.system(.title, design: .rounded, weight: .heavy))
                .minimumScaleFactor(0.4)
                .foregroundStyle(.white)
                .frame(maxWidth: 64, minHeight: 44)
                .aspectRatio(1, contentMode: .fit)
                .background(isPicked ? Theme.absent.opacity(0.4) : Theme.accent, in: Circle())
        }
        .buttonStyle(.plain)
        .disabled(isPicked)
        .accessibilityLabel(String(letters[index]))
    }

    private func spoken(_ target: String, isFound: Bool) -> String {
        if isFound { return "\(target.lowercased()), found" }
        let hint = puzzle.hinted[target, default: 0]
        let start = hint > 0 ? ", starts with \(target.prefix(hint).map(String.init).joined(separator: " "))" : ""
        return "\(target.count)-letter word, not found yet\(start)"
    }

    private func startNewPuzzle() {
        Task { await session.startNewPuzzle() }
    }

    private func submit() {
        guard let outcome = session.submit(word) else { return }
        message = outcome.message
        switch outcome {
        case .found, .bonus:
            AccessibilityNotification.Announcement("Found \(word.lowercased())").post()
            picked = []
            foundCount += 1
            if session.puzzle?.isFinished == true { confettiBurst += 1 }
        case .alreadyFound, .tooShort, .notAWord:
            withAnimation(.linear(duration: 0.4)) { missCount += 1 }
        }
    }
}
