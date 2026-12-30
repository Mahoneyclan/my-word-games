// One game: the hidden answer, the guesses so far, and whether it's won, lost or still going.
// Saved as-is so a game can resume, so stored property names must never change.

/// A submitted guess and its marks.
struct ScoredGuess: Codable, Equatable, Sendable {
    let word: String
    let marks: [LetterMark]
}

struct Game: Codable, Equatable, Sendable {
    static let maxGuesses = 6

    enum Status: Equatable, Sendable { case playing, won, lost }

    /// Why a guess wasn't accepted. A rejected guess doesn't use up a try.
    enum Rejection: Error, Equatable, Sendable {
        case wrongLength
        case notInWordList
        case hardMode(HardModeProblem)
        case gameOver

        var message: String {
            switch self {
            case .wrongLength: "Not enough letters"
            case .notInWordList: "Not in word list"
            case .hardMode(let problem): problem.message
            case .gameOver: "This game is finished"
            }
        }
    }

    let answer: String
    let length: WordLength
    let hardMode: Bool
    private(set) var guesses: [ScoredGuess] = []

    init(answer: String, length: WordLength, hardMode: Bool) {
        self.answer = answer.uppercased()
        self.length = length
        self.hardMode = hardMode
    }

    var status: Status {
        if guesses.last?.word == answer { return .won }
        return guesses.count >= Self.maxGuesses ? .lost : .playing
    }

    /// Checks and records a guess. Throws a `Rejection` and changes nothing if it's not allowed.
    @discardableResult
    mutating func submit(_ word: String, allowed: WordLists) throws(Rejection) -> ScoredGuess {
        let guess = word.uppercased()
        guard status == .playing else { throw .gameOver }
        guard guess.count == length.rawValue else { throw .wrongLength }
        guard allowed.isAllowedGuess(guess) else { throw .notInWordList }
        if hardMode, let problem = HardMode.problem(with: guess, after: guesses) {
            throw .hardMode(problem)
        }
        let scored = ScoredGuess(word: guess, marks: Scoring.marks(guess: guess, answer: answer))
        guesses.append(scored)
        return scored
    }

    /// The best mark each letter has earned so far, for colouring the keyboard.
    var keyboardMarks: [Character: LetterMark] {
        var best: [Character: LetterMark] = [:]
        for guess in guesses {
            for (letter, mark) in zip(guess.word, guess.marks) {
                best[letter] = max(best[letter] ?? .absent, mark)
            }
        }
        return best
    }
}
