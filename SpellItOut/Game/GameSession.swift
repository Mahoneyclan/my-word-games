// Runs play for the screens: opens a word length (resuming its saved game or starting a new
// one), takes guesses, records results in the stats and saves after every change.
import Foundation
import Observation

@MainActor
@Observable
final class GameSession {
    private(set) var length: WordLength = .standard
    private(set) var game: Game?
    private(set) var stats = Stats()
    /// A plain message when something went wrong, with technical detail for "Details".
    private(set) var problem: (message: String, detail: String)?

    private let store: any ProgressStoring
    private let loadLists: @Sendable (WordLength) async throws -> WordLists
    private let shuffle: ([String]) -> [String]
    private let widget: (any WidgetUpdating)?
    private let includesSensitive: () -> Bool
    private var lists: [WordLength: WordLists] = [:]
    private var queue = AnswerQueue()

    init(store: any ProgressStoring,
         loadLists: @escaping @Sendable (WordLength) async throws -> WordLists,
         shuffle: @escaping ([String]) -> [String] = { $0.shuffled() },
         widget: (any WidgetUpdating)? = nil,
         includesSensitive: @escaping () -> Bool = { false }) {
        self.store = store
        self.loadLists = loadLists
        self.shuffle = shuffle
        self.widget = widget
        self.includesSensitive = includesSensitive
    }

    /// Switches to `length`: resumes its saved game (even a finished one, so the result
    /// still shows) or starts a new one if there's none.
    func open(_ length: WordLength, hardMode: Bool) async {
        self.length = length
        problem = nil
        do {
            if lists[length] == nil {
                lists[length] = try await loadLists(length)
            }
            let saved = try store.progress(for: length)
            stats = saved.stats
            queue = saved.queue
            game = saved.currentGame
            widget?.showStreak(stats.currentStreak, letters: length.rawValue)
            if game == nil {
                startNewGame(hardMode: hardMode)
            }
        } catch {
            report("Couldn't open the \(length.rawValue)-letter game.", error)
        }
    }

    /// Opens from a tap on the widget: an unfinished game resumes (a new one would count it as
    /// a loss); after a finished game, a new one starts.
    func openFromWidget(_ length: WordLength, hardMode: Bool) async {
        await open(length, hardMode: hardMode)
        if problem == nil, let game, game.status != .playing {
            startNewGame(hardMode: hardMode)
        }
    }

    /// True when starting a new game would give up the current one, and so count as a loss:
    /// it's unfinished and has at least one guess.
    var newGameGivesUp: Bool {
        guard let game else { return false }
        return game.status == .playing && !game.guesses.isEmpty
    }

    /// Starts a new game, recording the current one as a loss if it's given up
    /// (see `newGameGivesUp`). Returns the given-up game's answer so it can be shown.
    @discardableResult
    func giveUpAndStartNewGame(hardMode: Bool) -> String? {
        guard newGameGivesUp, let givenUp = game else {
            startNewGame(hardMode: hardMode)
            return nil
        }
        stats.recordGiveUp()
        reportResultToWidget()
        startNewGame(hardMode: hardMode)
        return givenUp.answer
    }

    /// Starts a fresh game at the current length.
    func startNewGame(hardMode: Bool) {
        guard let words = lists[length],
              let answer = queue.next(from: words.answers,
                                      skipping: words.skipped(includeSensitive: includesSensitive()),
                                      shuffle: shuffle)
        else {
            problem = ("No words are available for \(length.rawValue)-letter games.",
                       "The \(length.rawValue)-letter answer list is empty or didn't load.")
            return
        }
        game = Game(answer: answer, length: length, hardMode: hardMode)
        save()
    }

    /// Submits a guess. Returns why it was rejected, or nil if it was accepted.
    func submit(_ word: String) -> Game.Rejection? {
        guard var current = game, let words = lists[length] else { return .gameOver }
        do {
            try current.submit(word, allowed: words)
        } catch {
            return error
        }
        game = current
        if current.status != .playing {
            stats.record(current)
            reportResultToWidget()
        }
        save()
        return nil
    }

    private func reportResultToWidget() {
        widget?.showStreak(stats.currentStreak, letters: length.rawValue)
        widget?.countFinishedGame()
    }

    private func save() {
        do {
            try store.save(LengthProgress(stats: stats, queue: queue, currentGame: game), for: length)
        } catch {
            report("Couldn't save your game. Your progress may not be kept.", error)
        }
    }

    private func report(_ message: String, _ error: any Error) {
        problem = (message, String(describing: error))
    }
}
