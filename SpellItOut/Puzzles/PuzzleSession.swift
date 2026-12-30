// Runs Make a Word and Change a Word for the screens: opens the saved puzzle or makes a new
// one, applies moves, counts results and saves after every change.
import Foundation
import Observation

/// What a game's puzzle must provide for `PuzzleSession` to run it.
protocol WordPuzzle: Codable, Equatable, Sendable {
    associatedtype Stats: PuzzleStats
    /// The saved row's name. Stored, so it must never change.
    static var storageKey: String { get }
    /// Makes the next puzzle, taking its starting word from `queue`. Nil if there's none to make.
    static func next(from book: WordBook, queue: inout AnswerQueue) -> Self?
    var isFinished: Bool { get }
    /// True once a new puzzle would throw something away.
    var hasProgress: Bool { get }
}

/// Results for one game. Stored names must never change.
protocol PuzzleStats: Codable, Equatable, Sendable {
    init()
    var puzzlesFinished: Int { get set }
}

/// Everything kept for one game. Stored names must never change.
struct PuzzleProgress<Puzzle: WordPuzzle>: Codable, Equatable, Sendable {
    var stats = Puzzle.Stats()
    var queue = AnswerQueue()
    /// The latest puzzle, finished or not.
    var currentPuzzle: Puzzle?
}

@MainActor
@Observable
final class PuzzleSession<Puzzle: WordPuzzle> {
    private(set) var progress = PuzzleProgress<Puzzle>()
    /// A plain message when something went wrong, with technical detail for "Details".
    private(set) var problem: (message: String, detail: String)?

    /// The word lists, following the "Include sensitive words" setting as it is now.
    var book: WordBook? {
        guard var book = loadedBook else { return nil }
        book.includesSensitive = includesSensitive()
        return book
    }
    private var loadedBook: WordBook?
    private let store: any PuzzleStoring
    private let loadBook: @Sendable () async throws -> WordBook
    private let widget: (any WidgetUpdating)?
    private let includesSensitive: () -> Bool
    private var isMakingPuzzle = false

    var puzzle: Puzzle? { progress.currentPuzzle }

    /// True when a new puzzle would throw away an unfinished one.
    var newPuzzleLosesProgress: Bool {
        guard let puzzle else { return false }
        return !puzzle.isFinished && puzzle.hasProgress
    }

    init(store: any PuzzleStoring,
         loadBook: @escaping @Sendable () async throws -> WordBook,
         widget: (any WidgetUpdating)? = nil,
         includesSensitive: @escaping () -> Bool = { false }) {
        self.store = store
        self.loadBook = loadBook
        self.widget = widget
        self.includesSensitive = includesSensitive
    }

    /// Resumes the saved puzzle, or makes one if there's none.
    func open() async {
        guard !isMakingPuzzle else { return }
        problem = nil
        do {
            if loadedBook == nil { loadedBook = try await loadBook() }
            progress = try store.load(PuzzleProgress<Puzzle>.self, for: Puzzle.storageKey)
                ?? PuzzleProgress()  // first time this game is played
        } catch {
            report("Couldn't open your saved puzzle.", error)
            return
        }
        if puzzle == nil { await startNewPuzzle() }
    }

    func startNewPuzzle() async {
        guard !isMakingPuzzle, let book else { return }  // a second tap while one is being made
        isMakingPuzzle = true
        defer { isMakingPuzzle = false }
        guard let made = await Self.makePuzzle(from: book, queue: progress.queue) else {
            problem = ("Couldn't make a new puzzle.", "No word in the lists makes a suitable puzzle.")
            return
        }
        progress.currentPuzzle = made.puzzle
        progress.queue = made.queue
        save()
    }

    /// Applies one move to the puzzle and its stats, then saves. Nil if there's no puzzle to play.
    func play<Outcome>(_ move: (inout Puzzle, inout Puzzle.Stats, WordBook) -> Outcome) -> Outcome? {
        guard var puzzle, !puzzle.isFinished, let book else { return nil }
        let outcome = move(&puzzle, &progress.stats, book)
        progress.currentPuzzle = puzzle
        if puzzle.isFinished {
            progress.stats.puzzlesFinished += 1
            widget?.countFinishedGame()
        }
        save()
        return outcome
    }

    /// Searching the lists takes a moment, so it's kept off the main thread.
    nonisolated private static func makePuzzle(
        from book: WordBook, queue: AnswerQueue) async -> (puzzle: Puzzle, queue: AnswerQueue)? {
        var queue = queue
        return Puzzle.next(from: book, queue: &queue).map { ($0, queue) }
    }

    private func save() {
        do {
            try store.save(progress, for: Puzzle.storageKey)
        } catch {
            report("Couldn't save your puzzle. Your progress may not be kept.", error)
        }
    }

    private func report(_ message: String, _ error: any Error) {
        problem = (message, String(describing: error))
    }
}
