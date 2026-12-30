// The Guess the Word play screen: word-length menu, new game, stats and settings buttons, the board, a
// message banner and the keyboard. Shows the end-of-game sheet and confetti when a game finishes.
import SwiftUI

struct GameScreen: View {
    let session: GameSession
    let game: Game
    let onShowGames: () -> Void
    @Binding var hardMode: Bool
    @Binding var savedLength: Int

    @State private var input = GuessInput(maxLetters: WordLength.standard.rawValue)
    @State private var message: String?
    @State private var shakeCount = 0
    @State private var showingEnd = false
    @State private var showingStats = false
    @State private var showingSettings = false
    @State private var confirmingGiveUp = false
    @State private var confettiBurst = 0
    @State private var acceptedCount = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                BoardView(game: game, typed: input.slots,
                          selected: input.cursor < input.maxLetters ? input.cursor : nil,
                          onSelect: { input.select($0) }, shakeCount: shakeCount)
                    .padding(.horizontal, 24)
                    .messageBanner($message)
                if game.status == .playing {
                    KeyboardView(marks: game.keyboardMarks, onLetter: { input.type($0) },
                                 onEnter: submit, onDelete: { input.delete() })
                        .padding(.horizontal, 6)
                } else {
                    Button("See result") { showingEnd = true }
                        .buttonStyle(.borderedProminent).tint(Theme.accent).controlSize(.large)
                        .frame(minHeight: 56)
                }
            }
            .padding(.bottom, 8)
            .navigationTitle("Guess the Word")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbar }
            .overlay { ConfettiView(burst: confettiBurst).allowsHitTesting(false) }
        }
        .sensoryFeedback(.error, trigger: shakeCount)
        .sensoryFeedback(.success, trigger: confettiBurst)
        .sensoryFeedback(.impact(weight: .light), trigger: acceptedCount)
        .sheet(isPresented: $showingEnd) {
            EndOfGameView(game: game, stats: session.stats) {
                showingEnd = false
                session.startNewGame(hardMode: hardMode)
            }
        }
        .confirmationDialog("Give up this game?", isPresented: $confirmingGiveUp,
                            titleVisibility: .visible) {
            Button("Give up and start a new game", role: .destructive) { startNewGame() }
            Button("Keep playing", role: .cancel) {}
        } message: {
            Text("It counts as a loss and ends your winning streak.")
        }
        .sheet(isPresented: $showingStats) {
            StatsView(length: session.length, stats: session.stats)
        }
        .sheet(isPresented: $showingSettings) { SettingsView() }
        .onChange(of: game.length, initial: true) { _, length in
            input = GuessInput(maxLetters: length.rawValue)
        }
        .onChange(of: game.answer) {
            input.clear()
            showingEnd = false  // or the result sheet would show the new game's answer
        }
    }

    @ToolbarContentBuilder
    private var toolbar: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Menu {
                Picker("Word length", selection: lengthBinding) {
                    ForEach(WordLength.allCases, id: \.self) { length in
                        Text("\(length.rawValue) letters").tag(length)
                    }
                }
            } label: {
                ToolbarMenuLabel(text: "\(game.length.rawValue) letters")
            }
        }
        GameToolbar(newTitle: "New game", onShowGames: onShowGames, onNew: {
            if session.newGameGivesUp { confirmingGiveUp = true } else { startNewGame() }
        }, onStats: { showingStats = true }, onSettings: { showingSettings = true })
    }

    private var lengthBinding: Binding<WordLength> {
        Binding(get: { game.length }, set: { newLength in
            savedLength = newLength.rawValue
            Task { await session.open(newLength, hardMode: hardMode) }
        })
    }

    private func submit() {
        if let rejection = session.submit(input.letters) {
            withAnimation(.linear(duration: 0.4)) { shakeCount += 1 }
            message = rejection.message
            return
        }
        input.clear()
        acceptedCount += 1
        guard let finished = session.game, finished.status != .playing else { return }
        // Let the last row finish flipping before celebrating.
        Task {
            try? await Task.sleep(for: .seconds(1.6))  // cancellation only skips the pause
            guard session.game == finished else { return }  // a new game has already started
            if finished.status == .won { confettiBurst += 1 }
            showingEnd = true
        }
    }

    private func startNewGame() {
        if let answer = session.giveUpAndStartNewGame(hardMode: hardMode) {
            message = "The word was \(answer)"
        }
    }
}
