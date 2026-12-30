// Opens Guess the Word at the last-used word length, then shows the game, a loading
// indicator, or a plain message if something went wrong.
import SwiftUI

struct GuessTheWordView: View {
    let session: GameSession
    /// Set by a tap on the widget; cleared once the game has opened.
    @Binding var openedFromWidget: Bool
    let onShowGames: () -> Void
    /// Stored settings keys: never rename.
    @AppStorage("hardMode") private var hardMode = false
    @AppStorage("wordLength") private var savedLength = WordLength.standard.rawValue

    var body: some View {
        Group {
            if let problem = session.problem {
                ProblemView(message: problem.message, detail: problem.detail,
                            onRetry: { Task { await open() } }, onShowGames: onShowGames)
            } else if let game = session.game {
                GameScreen(session: session, game: game, onShowGames: onShowGames,
                           hardMode: $hardMode, savedLength: $savedLength)
            } else {
                ProgressView("Loading words…")
            }
        }
        .task { await open() }
        .onChange(of: openedFromWidget) {
            if openedFromWidget { Task { await open() } }  // tapped while this screen was showing
        }
    }

    private func open() async {
        let length = WordLength(rawValue: savedLength) ?? .standard
        if openedFromWidget {
            openedFromWidget = false
            await session.openFromWidget(length, hardMode: hardMode)
        } else {
            await session.open(length, hardMode: hardMode)
        }
    }
}
