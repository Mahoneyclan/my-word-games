// Results for one word length: games played, wins, winning streaks and how many guesses
// each win took. Saved with the player's progress, so stored names must never change.

struct Stats: Codable, Equatable, Sendable {
    var played = 0
    var wins = 0
    /// Wins in a row; a loss resets it to 0.
    var currentStreak = 0
    var bestStreak = 0
    /// Index 0 counts wins in 1 guess, index 5 wins in 6 guesses.
    var winsByGuessCount = Array(repeating: 0, count: Game.maxGuesses)

    var winPercent: Int {
        played == 0 ? 0 : Int((Double(wins) / Double(played) * 100).rounded())
    }

    mutating func record(_ game: Game) {
        switch game.status {
        case .playing:
            return
        case .won:
            played += 1
            wins += 1
            currentStreak += 1
            bestStreak = max(bestStreak, currentStreak)
            let index = game.guesses.count - 1
            if winsByGuessCount.indices.contains(index) {
                winsByGuessCount[index] += 1
            }
        case .lost:
            played += 1
            currentStreak = 0
        }
    }

    /// An unfinished game given up for a new one counts as a loss.
    mutating func recordGiveUp() {
        played += 1
        currentStreak = 0
    }
}
