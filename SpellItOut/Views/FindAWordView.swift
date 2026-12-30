// Opens Find a Word at the last-used puzzle size, then shows the puzzle, a loading
// indicator, or a plain message if something went wrong.
import SwiftUI

struct FindAWordView: View {
    let session: FindAWordSession
    let onShowGames: () -> Void
    /// Stored settings key: never rename.
    @AppStorage("findAWordSize") private var savedSize = PuzzleSize.standard.rawValue

    var body: some View {
        Group {
            if let problem = session.problem {
                ProblemView(message: problem.message, detail: problem.detail,
                            onRetry: { Task { await open() } }, onShowGames: onShowGames)
            } else if let puzzle = session.puzzle {
                FindAWordScreen(session: session, puzzle: puzzle, onShowGames: onShowGames,
                                savedSize: $savedSize)
            } else {
                ProgressView("Making a puzzle…")
            }
        }
        .task { await open() }
    }

    private func open() async {
        await session.open(PuzzleSize(rawValue: savedSize) ?? .standard)
    }
}
