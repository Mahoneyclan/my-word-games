// One Change a Word puzzle: turn one four-letter word into another, a letter at a time, with
// a real word at every step. Every puzzle can be solved using common words. Saved, so stored
// names must never change.

struct ChangeAWordStats: PuzzleStats {
    var puzzlesFinished = 0
    /// Puzzles finished in as few steps as common words allow, or fewer.
    var fewestSteps = 0
}

struct ChangeAWordPuzzle: WordPuzzle {
    typealias Stats = ChangeAWordStats

    enum Outcome: Equatable {
        case moved, alreadyUsed, notAWord

        var message: String? {
            switch self {
            case .moved: nil
            case .alreadyUsed: "You've used that word"
            case .notAWord: "Not in word list"
            }
        }
    }

    static let storageKey = "changeAWord"
    /// How many steps apart the two words are.
    static let distances = 3...5

    let start: String
    let target: String
    /// The fewest steps it takes using common words.
    let fewest: Int
    /// The words made so far, not counting `start`.
    private(set) var steps: [String] = []

    init(start: String, target: String, fewest: Int) {
        self.start = start
        self.target = target
        self.fewest = fewest
    }

    var current: String { steps.last ?? start }
    var isFinished: Bool { current == target }
    var hasProgress: Bool { !steps.isEmpty }

    static func next(from book: WordBook, queue: inout AnswerQueue) -> ChangeAWordPuzzle? {
        let common = book.common(.four)
        let words = Set(common)
        for _ in common {
            guard let start = book.nextStart(.four, queue: &queue) else { return nil }
            let reachable = WordLadder.distances(from: start, in: words, upTo: distances.upperBound)
                .filter { distances.contains($0.value) }
            if let target = reachable.randomElement() {
                return ChangeAWordPuzzle(start: start, target: target.key, fewest: target.value)
            }
        }
        return nil
    }

    /// Changes the letter at `index` of the current word.
    mutating func change(_ index: Int, to letter: Character, book: WordBook) -> Outcome {
        var letters = Array(current)
        guard letters.indices.contains(index) else { return .notAWord }
        letters[index] = letter
        let word = String(letters)
        guard word != start, !steps.contains(word) else { return .alreadyUsed }
        guard book.isWord(word) else { return .notAWord }
        steps.append(word)
        return .moved
    }

    mutating func undo() {
        if !steps.isEmpty { steps.removeLast() }
    }

    /// A good next word from here, or nil if every way on needs a word already used.
    /// Tries common words first.
    func suggestion(from book: WordBook) -> String? {
        let used = Set(steps + [start])
        let common = Set(book.common(.four)).subtracting(used)
        if let word = WordLadder.nextStep(from: current, to: target, in: common) { return word }
        let all = book.suggestible(.four).subtracting(used)
        return WordLadder.nextStep(from: current, to: target, in: all)
    }
}

/// Finds ways between words that differ by one letter.
enum WordLadder {
    private static let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")

    /// How many steps away each word is, up to `limit`. Includes `start` itself, at 0.
    static func distances(from start: String, in words: Set<String>, upTo limit: Int) -> [String: Int] {
        var distances = [start: 0]
        var edge = [start]
        for steps in 1...max(1, limit) {
            var next: [String] = []
            for word in edge {
                for neighbour in neighbours(of: word, in: words) where distances[neighbour] == nil {
                    distances[neighbour] = steps
                    next.append(neighbour)
                }
            }
            if next.isEmpty { break }
            edge = next
        }
        return distances
    }

    /// The first step of a shortest way from `start` to `end`, or nil if there isn't one.
    static func nextStep(from start: String, to end: String, in words: Set<String>) -> String? {
        let fromEnd = distances(from: end, in: words.union([start]), upTo: words.count)
        guard let here = fromEnd[start] else { return nil }
        return neighbours(of: start, in: words).first { fromEnd[$0] == here - 1 }
    }

    private static func neighbours(of word: String, in words: Set<String>) -> [String] {
        let letters = Array(word)
        return letters.indices.flatMap { index in
            alphabet.compactMap { letter in
                guard letter != letters[index] else { return nil }
                var changed = letters
                changed[index] = letter
                let word = String(changed)
                return words.contains(word) ? word : nil
            }
        }
    }
}

typealias ChangeAWordSession = PuzzleSession<ChangeAWordPuzzle>

extension PuzzleSession where Puzzle == ChangeAWordPuzzle {
    func change(_ index: Int, to letter: Character) -> ChangeAWordPuzzle.Outcome? {
        play { puzzle, stats, book in
            let outcome = puzzle.change(index, to: letter, book: book)
            if puzzle.isFinished, puzzle.steps.count <= puzzle.fewest { stats.fewestSteps += 1 }
            return outcome
        }
    }

    func undo() { _ = play { puzzle, _, _ in puzzle.undo() } }

    /// Looks for the next word off the main thread: it may search the whole list.
    func suggestion() async -> String? {
        guard let puzzle, let book else { return nil }
        return await Self.suggestion(for: puzzle, from: book)
    }

    nonisolated private static func suggestion(for puzzle: ChangeAWordPuzzle, from book: WordBook) async -> String? {
        puzzle.suggestion(from: book)
    }
}
