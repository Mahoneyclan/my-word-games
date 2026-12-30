// Checks answer order (no repeats until all are used), stats and streaks, saving and
// resuming a game, and the SwiftData store (in memory).
import Foundation
import SwiftData
import Testing
@testable import SpellItOut

struct AnswerQueueTests {
    @Test func noRepeatsUntilAllUsedThenReshuffles() {
        var queue = AnswerQueue()
        let answers = ["AAAA", "BBBB", "CCCC"]
        var round = Set<String>()
        for _ in answers {
            round.insert(queue.next(from: answers) ?? "")
        }
        #expect(round == Set(answers))
        let afterRound = queue.next(from: answers)
        #expect(afterRound != nil)  // reshuffled, not stuck
    }

    @Test func wordsRemovedFromTheListAreSkipped() {
        var queue = AnswerQueue()
        _ = queue.next(from: ["AAAA", "BBBB", "CCCC"]) { $0 }  // takes CCCC, leaves AAAA, BBBB
        let next = queue.next(from: ["AAAA", "CCCC"]) { $0 }
        #expect(next == "AAAA")
    }

    @Test func skippedWordsComeUpOnlyOnceTheyAreAllowed() {
        var queue = AnswerQueue()
        let answers = ["AAAA", "BBBB", "CCCC"]
        let first = queue.next(from: answers, skipping: ["CCCC", "AAAA"]) { $0 }
        #expect(first == "BBBB")
        let allowed = queue.next(from: answers) { $0 }  // AAAA is still waiting its turn
        #expect(allowed == "AAAA")
        let none = queue.next(from: answers, skipping: Set(answers)) { $0 }
        #expect(none == nil)
    }

    @Test func emptyListGivesNoAnswer() {
        var queue = AnswerQueue()
        let next = queue.next(from: [])
        #expect(next == nil)
    }
}

struct StatsTests {
    private func finished(won: Bool, guesses: Int) throws -> Game {
        let lists = WordLists(length: .four, answers: ["GOAL"], guesses: ["GOAL", "MISS"])
        var game = Game(answer: "GOAL", length: .four, hardMode: false)
        for _ in 1..<guesses { try game.submit("MISS", allowed: lists) }
        try game.submit(won ? "GOAL" : "MISS", allowed: lists)
        return game
    }

    @Test func streaksCountWinsInARowAndALossResets() throws {
        var stats = Stats()
        stats.record(try finished(won: true, guesses: 3))
        stats.record(try finished(won: true, guesses: 1))
        #expect(stats.currentStreak == 2)
        stats.record(try finished(won: false, guesses: 6))
        #expect(stats.currentStreak == 0)
        #expect(stats.bestStreak == 2)
        stats.record(try finished(won: true, guesses: 6))
        #expect(stats.played == 4 && stats.wins == 3 && stats.winPercent == 75)
        #expect(stats.winsByGuessCount == [1, 0, 1, 0, 0, 1])
    }

    @Test func unfinishedGameIsNotCounted() {
        var stats = Stats()
        stats.record(Game(answer: "GOAL", length: .four, hardMode: false))
        #expect(stats == Stats())
    }
}

@MainActor
final class MemoryStore: ProgressStoring {
    var saved: [WordLength: LengthProgress] = [:]
    func progress(for length: WordLength) throws -> LengthProgress { saved[length] ?? LengthProgress() }
    func save(_ progress: LengthProgress, for length: WordLength) throws { saved[length] = progress }
}

@MainActor
struct GameSessionTests {
    nonisolated private static let five = WordLists(length: .five, answers: ["CRANE", "SLATE"],
                                        guesses: ["CRANE", "SLATE", "PLUMB"])
    private func session(_ store: MemoryStore) -> GameSession {
        GameSession(store: store, loadLists: { _ in Self.five }, shuffle: { $0 })
    }

    @Test func playingAGameSavesItAndAWinIsRecorded() async {
        let store = MemoryStore()
        let session = session(store)
        await session.open(.five, hardMode: false)
        #expect(session.game?.answer == "SLATE")  // shuffle is the identity; last one first
        #expect(session.submit("PLUMB") == nil)
        #expect(store.saved[.five]?.currentGame?.guesses.count == 1)
        #expect(session.submit("SLATE") == nil)
        #expect(session.stats.wins == 1)
        #expect(store.saved[.five]?.stats.wins == 1)
    }

    @Test func reopeningResumesTheSavedGame() async {
        let store = MemoryStore()
        let first = session(store)
        await first.open(.five, hardMode: false)
        _ = first.submit("PLUMB")

        let second = session(store)
        await second.open(.five, hardMode: false)
        #expect(second.game?.guesses.map(\.word) == ["PLUMB"])
        #expect(second.game?.answer == first.game?.answer)
    }

    @Test(arguments: [(false, "CRANE"), (true, "SLATE")])
    func sensitiveAnswersFollowTheSetting(included: Bool, answer: String) async {
        var lists = Self.five
        lists.sensitive = ["SLATE"]
        let session = GameSession(store: MemoryStore(), loadLists: { [lists] _ in lists }, shuffle: { $0 },
                                  includesSensitive: { included })
        await session.open(.five, hardMode: false)
        #expect(session.game?.answer == answer)
        #expect(session.submit("SLATE") == nil)  // always a valid guess
    }

    @Test func newGameAfterAWinUsesTheNextAnswer() async {
        let session = session(MemoryStore())
        await session.open(.five, hardMode: false)
        _ = session.submit("SLATE")
        session.startNewGame(hardMode: false)
        #expect(session.game?.answer == "CRANE")
        #expect(session.game?.guesses.isEmpty == true)
    }

    @Test func givingUpAGameInProgressCountsAsALoss() async {
        let store = MemoryStore()
        let session = session(store)
        await session.open(.five, hardMode: false)
        _ = session.submit("SLATE")
        session.startNewGame(hardMode: false)
        #expect(session.stats.currentStreak == 1)
        _ = session.submit("PLUMB")
        #expect(session.newGameGivesUp)
        let givenUp = session.giveUpAndStartNewGame(hardMode: false)
        #expect(givenUp == "CRANE")
        #expect(session.game?.guesses.isEmpty == true)
        let saved = store.saved[.five]?.stats
        #expect(saved?.played == 2 && saved?.wins == 1 && saved?.currentStreak == 0)
        #expect(saved?.bestStreak == 1)
    }

    @Test(arguments: [[], ["SLATE"]])
    func newGameWithNoGuessesOrAfterTheEndIsNotAGiveUp(guesses: [String]) async {
        let session = session(MemoryStore())
        await session.open(.five, hardMode: false)
        for word in guesses { _ = session.submit(word) }
        let statsBefore = session.stats
        #expect(!session.newGameGivesUp)
        #expect(session.giveUpAndStartNewGame(hardMode: false) == nil)
        #expect(session.stats == statsBefore)
        #expect(session.game?.answer == "CRANE")
    }

    @Test func rejectedGuessIsReturnedAndNothingSaved() async {
        let store = MemoryStore()
        let session = session(store)
        await session.open(.five, hardMode: false)
        #expect(session.submit("ZZZZZ") == .notInWordList)
        #expect(store.saved[.five]?.currentGame?.guesses.isEmpty == true)
    }

    @Test func listThatFailsToLoadShowsAProblem() async {
        struct Broken: Error {}
        let session = GameSession(store: MemoryStore(), loadLists: { _ in throw Broken() })
        await session.open(.six, hardMode: false)
        #expect(session.problem?.message == "Couldn't open the 6-letter game.")
        #expect(session.game == nil)
    }
}

@MainActor
struct SwiftDataProgressStoreTests {
    @Test func savesUpdatesAndKeepsLengthsApart() throws {
        let container = try ModelContainer(
            for: SavedProgress.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true))
        let store = SwiftDataProgressStore(container: container)
        #expect(try store.progress(for: .five) == LengthProgress())

        var progress = LengthProgress()
        progress.stats.wins = 1
        try store.save(progress, for: .five)
        progress.stats.wins = 2
        try store.save(progress, for: .five)

        #expect(try store.progress(for: .five).stats.wins == 2)
        #expect(try store.progress(for: .four) == LengthProgress())
        #expect(try container.mainContext.fetchCount(FetchDescriptor<SavedProgress>()) == 1)
    }
}
