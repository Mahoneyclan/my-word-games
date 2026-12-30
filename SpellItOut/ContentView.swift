// The root screen: the games menu, or the game picked from it. Games replace the menu rather
// than sliding over it, so a sideways drag in Find a Word can't trigger "swipe to go back".
import SwiftUI

struct ContentView: View {
    let guessSession: GameSession
    let findSession: FindAWordSession
    let makeSession: MakeAWordSession
    let changeSession: ChangeAWordSession
    @State private var openGame: WordGame?
    @State private var openedFromWidget = false

    var body: some View {
        Group {
            switch openGame {
            case nil: GamesMenuView { openGame = $0 }
            case .guessTheWord:
                GuessTheWordView(session: guessSession, openedFromWidget: $openedFromWidget) { openGame = nil }
            case .findAWord: FindAWordView(session: findSession) { openGame = nil }
            case .makeAWord:
                PuzzleGameView(session: makeSession, onShowGames: showGames) {
                    MakeAWordScreen(session: makeSession, puzzle: $0, onShowGames: showGames)
                }
            case .changeAWord:
                PuzzleGameView(session: changeSession, onShowGames: showGames) {
                    ChangeAWordScreen(session: changeSession, puzzle: $0, onShowGames: showGames)
                }
            }
        }
        .animation(.default, value: openGame)
        .tint(Theme.accent)
        .onOpenURL { url in
            guard url == WidgetLink.play else { return }
            openedFromWidget = true
            openGame = .guessTheWord
        }
    }

    private func showGames() { openGame = nil }
}
