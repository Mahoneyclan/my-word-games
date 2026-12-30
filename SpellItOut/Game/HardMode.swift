// Hard mode: letters already found must be used. A right-place letter must stay in its
// place, and every letter found (right or wrong place) must appear in later guesses, as many
// times as it has been found in a single earlier guess.

/// Why a guess breaks the hard-mode rules. Positions count from 1 for showing to the player.
enum HardModeProblem: Equatable, Sendable {
    case letterMustBeAt(letter: Character, position: Int)
    case mustContain(letter: Character)

    var message: String {
        switch self {
        case .letterMustBeAt(let letter, let position):
            "Letter \(position) must be \(letter)"
        case .mustContain(let letter):
            "Guess must contain \(letter)"
        }
    }
}

enum HardMode {
    /// The first rule `guess` breaks, given the guesses already made, or nil if it's fine.
    static func problem(with guess: String, after previous: [ScoredGuess]) -> HardModeProblem? {
        let letters = Array(guess)
        for earlier in previous {
            let earlierLetters = Array(earlier.word)
            for (i, mark) in earlier.marks.enumerated()
            where mark == .correct && letters[i] != earlierLetters[i] {
                return .letterMustBeAt(letter: earlierLetters[i], position: i + 1)
            }
        }
        let required = requiredCounts(previous)
        for letter in required.keys.sorted() {
            if letters.filter({ $0 == letter }).count < required[letter, default: 0] {
                return .mustContain(letter: letter)
            }
        }
        return nil
    }

    /// For each found letter, the most times it was found in any one earlier guess.
    private static func requiredCounts(_ previous: [ScoredGuess]) -> [Character: Int] {
        var required: [Character: Int] = [:]
        for earlier in previous {
            var found: [Character: Int] = [:]
            for (letter, mark) in zip(earlier.word, earlier.marks) where mark != .absent {
                found[letter, default: 0] += 1
            }
            required.merge(found) { max($0, $1) }
        }
        return required
    }
}
