// Opens Make a Word or Change a Word, then shows the puzzle, a loading indicator, or a plain
// message if something went wrong.
import SwiftUI

struct PuzzleGameView<Puzzle: WordPuzzle, Screen: View>: View {
    let session: PuzzleSession<Puzzle>
    let onShowGames: () -> Void
    @ViewBuilder let screen: (Puzzle) -> Screen

    var body: some View {
        Group {
            if let problem = session.problem {
                ProblemView(message: problem.message, detail: problem.detail,
                            onRetry: { Task { await session.open() } }, onShowGames: onShowGames)
            } else if let puzzle = session.puzzle {
                screen(puzzle)
            } else {
                ProgressView("Making a puzzle…")
            }
        }
        .task { await session.open() }
    }
}
