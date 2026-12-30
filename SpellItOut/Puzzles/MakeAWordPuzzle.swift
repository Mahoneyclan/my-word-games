// One Make a Word puzzle: six jumbled letters and the common words they make. Finding every
// one finishes it; rarer real words are a bonus. Saved, so stored names must never change.

struct MakeAWordStats: PuzzleStats {
    var puzzlesFinished = 0
    var wordsFound = 0
    var bonusWords = 0
}

struct MakeAWordPuzzle: WordPuzzle {
    typealias Stats = MakeAWordStats

    enum Outcome: Equatable {
        case found, bonus, alreadyFound, tooShort, notAWord

        var message: String? {
            switch self {
            case .found: nil
            case .bonus: "Bonus word!"
            case .alreadyFound: "You've found that one"
            case .tooShort: "Use at least 4 letters"
            case .notAWord: "Not in word list"
            }
        }
    }

    static let storageKey = "makeAWord"
    /// Letters that make fewer words than this are skipped.
    static let fewestTargets = 8

    /// The six letters in the order they're shown.
    private(set) var letters: String
    /// The words to find, shortest first.
    let targets: [String]
    private(set) var found: [String] = []
    private(set) var bonus: [String] = []
    /// How many letters hints have shown of each word.
    private(set) var hinted: [String: Int] = [:]

    init(letters: String, targets: [String]) {
        self.letters = letters
        self.targets = targets
    }

    var isFinished: Bool { found.count == targets.count }
    var hasProgress: Bool { !found.isEmpty || !bonus.isEmpty }

    static func next(from book: WordBook, queue: inout AnswerQueue) -> MakeAWordPuzzle? {
        let common = WordLength.allCases.flatMap { book.common($0) }
        for _ in book.common(.six) {
            guard let start = book.nextStart(.six, queue: &queue) else { return nil }
            let targets = common.filter { canMake($0, from: start) }
            guard targets.count >= fewestTargets else { continue }
            var puzzle = MakeAWordPuzzle(letters: start, targets: targets.sorted {
                ($0.count, $0) < ($1.count, $1)
            })
            puzzle.shuffle()
            return puzzle
        }
        return nil
    }

    static func canMake(_ word: String, from letters: String) -> Bool {
        var left = Array(letters)
        return word.allSatisfy { letter in
            guard let index = left.firstIndex(of: letter) else { return false }
            left.remove(at: index)
            return true
        }
    }

    /// Puts the letters in a new order that doesn't spell one of the words.
    mutating func shuffle() {
        let before = letters
        for _ in 0..<20 {
            letters = String(before.shuffled())
            if letters != before, !targets.contains(letters) { return }
        }
    }

    mutating func submit(_ word: String, book: WordBook) -> Outcome {
        guard word.count >= 4 else { return .tooShort }
        guard !found.contains(word), !bonus.contains(word) else { return .alreadyFound }
        guard Self.canMake(word, from: letters) else { return .notAWord }
        if targets.contains(word) {
            found.append(word)
            return .found
        }
        guard book.isWord(word) else { return .notAWord }
        bonus.append(word)
        return .bonus
    }

    /// Shows one more letter of the first word not found yet. Never shows a whole word.
    /// Returns false when there's nothing left to show.
    mutating func hint() -> Bool {
        guard let word = targets.first(where: { !found.contains($0) && hinted[$0, default: 0] < $0.count - 1 })
        else { return false }
        hinted[word, default: 0] += 1
        return true
    }

    /// The word if it's been found, otherwise any hinted letters and a dot for each of the rest.
    func shown(_ target: String) -> String {
        if found.contains(target) { return target }
        let count = hinted[target, default: 0]
        return target.prefix(count) + String(repeating: "•", count: target.count - count)
    }
}

typealias MakeAWordSession = PuzzleSession<MakeAWordPuzzle>

extension PuzzleSession where Puzzle == MakeAWordPuzzle {
    func submit(_ word: String) -> MakeAWordPuzzle.Outcome? {
        play { puzzle, stats, book in
            let outcome = puzzle.submit(word, book: book)
            if outcome == .found { stats.wordsFound += 1 }
            if outcome == .bonus { stats.bonusWords += 1 }
            return outcome
        }
    }

    func shuffle() { _ = play { puzzle, _, _ in puzzle.shuffle() } }

    func hint() -> Bool { play { puzzle, _, _ in puzzle.hint() } ?? false }
}
