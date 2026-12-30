// Builds the spoiler-free text shared from the end screen: a heading, then one row of
// coloured squares per guess, with no letters.
enum ShareText {
    /// The text to share, or nil while the game is still being played.
    static func make(for game: Game) -> String? {
        let score: String
        switch game.status {
        case .playing: return nil
        case .won: score = "\(game.guesses.count)"
        case .lost: score = "X"
        }
        let heading = "My Word Games · \(game.length.rawValue) letters · \(score)/\(Game.maxGuesses)"
            + (game.hardMode ? "*" : "")
        let rows = game.guesses.map { guess in guess.marks.map(square).joined() }
        return ([heading] + rows).joined(separator: "\n")
    }

    private static func square(_ mark: LetterMark) -> String {
        switch mark {
        case .correct: "🟦"
        case .present: "🟧"
        case .absent: "⬜"
        }
    }
}
