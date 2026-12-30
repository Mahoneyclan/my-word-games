// Checks Make a Word and Change a Word: their rules, that every puzzle made from the real
// word lists can be finished, hints, and saving and resuming.
import Foundation
import SwiftData
import Testing
@testable import SpellItOut

private func smallBook(_ words: [WordLength: (common: [String], rare: [String])]) -> WordBook {
    WordBook(lists: Dictionary(uniqueKeysWithValues: words.map { length, words in
        (length, WordLists(length: length, answers: words.common, guesses: Set(words.common + words.rare)))
    }))
}

/// "Include sensitive words" in the two puzzle games, using the real lists.
struct SensitiveWordTests {
    @Test func puzzlesLeaveSensitiveWordsOutUnlessIncluded() throws {
        var book = try WordBook.load()
        let sensitive = try #require(book.lists[.six]).sensitive
        #expect(sensitive.isDisjoint(with: WordLength.allCases.flatMap { book.common($0) }))
        #expect(sensitive.isDisjoint(with: book.suggestible(.four)))
        #expect(book.isWord("KILL"))  // still accepted when typed

        var queue = AnswerQueue()
        for _ in 0..<10 {
            let make = try #require(MakeAWordPuzzle.next(from: book, queue: &queue))
            #expect(sensitive.isDisjoint(with: make.targets))
        }
        book.includesSensitive = true
        #expect(book.common(.four).contains("KILL"))
        #expect(book.suggestible(.four).contains("KILL"))
    }
}

struct MakeAWordTests {
    private let book = smallBook([.four: (["TEAM", "MATE", "MEAT"], ["TAME"]), .five: (["STEAM"], [])])
    private let puzzle = MakeAWordPuzzle(letters: "STEAMO", targets: ["MATE", "MEAT", "TEAM", "STEAM"])

    @Test(arguments: [("TEAM", true), ("STEAM", true), ("MEET", false), ("TEAMS", true), ("TEAMX", false)])
    func eachLetterIsUsedOnce(word: String, possible: Bool) {
        #expect(MakeAWordPuzzle.canMake(word, from: "STEAMO") == possible)
    }

    @Test func wordsAreFoundOnceAndRareOnesAreABonus() {
        var puzzle = puzzle
        #expect(puzzle.submit("TEA", book: book) == .tooShort)
        #expect(puzzle.submit("MOAT", book: book) == .notAWord)
        #expect(puzzle.submit("TEAM", book: book) == .found)
        #expect(puzzle.submit("TEAM", book: book) == .alreadyFound)
        #expect(puzzle.submit("TAME", book: book) == .bonus)
        #expect(puzzle.submit("TAME", book: book) == .alreadyFound)
        #expect(!puzzle.isFinished)
        for word in ["MATE", "MEAT", "STEAM"] { #expect(puzzle.submit(word, book: book) == .found) }
        #expect(puzzle.isFinished)
    }

    @Test func hintsShowOneMoreLetterButNeverAWholeWord() {
        var puzzle = puzzle
        #expect(puzzle.shown("MATE") == "••••")
        let gaveHint = puzzle.hint()
        #expect(gaveHint)
        #expect(puzzle.shown("MATE") == "M•••")
        while puzzle.hint() {}
        #expect(puzzle.shown("MATE") == "MAT•")
        #expect(puzzle.shown("STEAM") == "STEA•")
    }

    @Test func puzzlesFromTheRealListsCanBeFinished() throws {
        let book = try WordBook.load()
        var queue = AnswerQueue()
        for _ in 0..<10 {
            var puzzle = try #require(MakeAWordPuzzle.next(from: book, queue: &queue))
            #expect(puzzle.letters.count == 6)
            #expect(puzzle.targets.count >= MakeAWordPuzzle.fewestTargets)
            #expect(!puzzle.targets.contains(puzzle.letters))  // the jumble doesn't give one away
            for word in puzzle.targets { #expect(puzzle.submit(word, book: book) == .found) }
            #expect(puzzle.isFinished)
        }
    }
}

struct ChangeAWordTests {
    // COLD to WARM in four: CORD, CARD, WARD, WARM. CORM is a rare way on.
    private let book = smallBook([.four: (["COLD", "CORD", "CARD", "WARD", "WARM"], ["CORM"])])
    private let puzzle = ChangeAWordPuzzle(start: "COLD", target: "WARM", fewest: 4)

    @Test func eachStepMustBeANewRealWord() {
        var puzzle = puzzle
        #expect(puzzle.change(0, to: "X", book: book) == .notAWord)
        #expect(puzzle.change(2, to: "R", book: book) == .moved)
        #expect(puzzle.change(2, to: "L", book: book) == .alreadyUsed)
        #expect(puzzle.change(1, to: "A", book: book) == .moved)
        puzzle.undo()
        #expect(puzzle.current == "CORD")
        #expect(puzzle.change(1, to: "A", book: book) == .moved)
        #expect(puzzle.change(0, to: "W", book: book) == .moved)
        #expect(!puzzle.isFinished)
        #expect(puzzle.change(3, to: "M", book: book) == .moved)
        #expect(puzzle.isFinished)
        #expect(puzzle.steps == ["CORD", "CARD", "WARD", "WARM"])
    }

    @Test func hintsLeadToTheEndAndSayWhenThereIsNoWayOn() {
        #expect(puzzle.suggestion(from: book) == "CORD")
        let island = smallBook([.four: (["COLD", "WARM"], [])])
        #expect(puzzle.suggestion(from: island) == nil)
    }

    @Test func puzzlesFromTheRealListsCanBeFinishedInTheFewestSteps() throws {
        let book = try WordBook.load()
        var queue = AnswerQueue()
        for _ in 0..<5 {
            var puzzle = try #require(ChangeAWordPuzzle.next(from: book, queue: &queue))
            #expect(ChangeAWordPuzzle.distances.contains(puzzle.fewest))
            while !puzzle.isFinished, puzzle.steps.count < 10 {
                let next = Array(try #require(puzzle.suggestion(from: book)))
                let index = try #require(next.indices.first { next[$0] != Array(puzzle.current)[$0] })
                #expect(puzzle.change(index, to: next[index], book: book) == .moved)
            }
            #expect(puzzle.steps.count == puzzle.fewest)
        }
    }
}

@MainActor
private final class CountingWidget: WidgetUpdating {
    var finished = 0
    func showStreak(_ streak: Int, letters: Int) {}
    func countFinishedGame() { finished += 1 }
}

@MainActor
struct PuzzleSessionTests {
    nonisolated private static let book = smallBook([.four: (["COLD", "CORD", "CARD", "WARD"], [])])

    private func store() throws -> SwiftDataPuzzleStore {
        SwiftDataPuzzleStore(container: try ModelContainer(
            for: SavedPuzzle.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)))
    }

    @Test func aPuzzleResumesAndFinishingItCountsOnce() async throws {
        let store = try store(), widget = CountingWidget()
        let first = ChangeAWordSession(store: store, loadBook: { Self.book }, widget: widget)
        await first.open()
        let word = try #require(await first.suggestion())
        let index = try #require(Array(word).indices.first { Array(word)[$0] != Array(first.puzzle?.current ?? "")[$0] })
        #expect(!first.newPuzzleLosesProgress)
        #expect(first.change(index, to: Array(word)[index]) == .moved)
        #expect(first.newPuzzleLosesProgress)

        let second = ChangeAWordSession(store: store, loadBook: { Self.book }, widget: widget)
        await second.open()
        #expect(second.puzzle == first.puzzle)
        #expect(second.puzzle?.steps == [word])
        while second.puzzle?.isFinished == false {
            let next = Array(try #require(await second.suggestion()))
            let current = Array(try #require(second.puzzle?.current))
            let index = try #require(next.indices.first { next[$0] != current[$0] })
            #expect(second.change(index, to: next[index]) == .moved)
        }
        #expect(second.progress.stats == ChangeAWordStats(puzzlesFinished: 1, fewestSteps: 1))
        #expect(widget.finished == 1)
        #expect(second.change(0, to: "B") == nil)  // finished, so nothing more to play
    }

    @Test func theTwoGamesAreSavedApart() async throws {
        let store = try store()
        let change = ChangeAWordSession(store: store, loadBook: { Self.book })
        await change.open()
        #expect(try store.load(PuzzleProgress<ChangeAWordPuzzle>.self, for: "changeAWord") == change.progress)
        #expect(try store.load(PuzzleProgress<MakeAWordPuzzle>.self, for: "makeAWord") == nil)
    }

    @Test func listsWithNoPuzzleInThemShowAProblem() async throws {
        let session = MakeAWordSession(store: try store(), loadBook: { Self.book })
        await session.open()
        #expect(session.problem?.message == "Couldn't make a new puzzle.")
    }
}
