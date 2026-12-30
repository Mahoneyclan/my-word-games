// Marks each letter of a guess against the answer: right place, in the word, or not in it.
// Handles repeated letters the standard way: a letter is only marked as often as it appears
// in the answer, and right-place matches are counted first.

/// The mark on one tile. Raw values are stored (saved games), so they must never change.
enum LetterMark: Int, Codable, Sendable, Comparable {
    case absent = 0
    case present = 1
    case correct = 2

    static func < (lhs: LetterMark, rhs: LetterMark) -> Bool { lhs.rawValue < rhs.rawValue }
}

enum Scoring {
    /// `guess` and `answer` must be the same length, in capitals.
    static func marks(guess: String, answer: String) -> [LetterMark] {
        let guessLetters = Array(guess)
        let answerLetters = Array(answer)
        precondition(guessLetters.count == answerLetters.count, "guess and answer lengths differ")

        var marks = Array(repeating: LetterMark.absent, count: guessLetters.count)
        var unmatched: [Character: Int] = [:]

        // Pass 1: right place. Answer letters not matched here are still up for grabs.
        for i in guessLetters.indices {
            if guessLetters[i] == answerLetters[i] {
                marks[i] = .correct
            } else {
                unmatched[answerLetters[i], default: 0] += 1
            }
        }
        // Pass 2: wrong place, left to right, only while unmatched copies remain.
        for i in guessLetters.indices where marks[i] != .correct {
            let letter = guessLetters[i]
            if let left = unmatched[letter], left > 0 {
                marks[i] = .present
                unmatched[letter] = left - 1
            }
        }
        return marks
    }
}
