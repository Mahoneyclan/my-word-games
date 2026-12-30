// Checks Find a Word: the bundled themes, puzzle making, picking squares, progress and stats,
// and that adding its saved data keeps existing Guess the Word stats.
import Foundation
import SwiftData
import Testing
@testable import SpellItOut

/// Repeatable "random" numbers (SplitMix64), so a failing puzzle can be made again.
private struct SeededRandom: RandomNumberGenerator {
    var state: UInt64
    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }
}

struct FindAWordGeneratorTests {
    /// Every straight line of the grid as text, both ways: a separate check from the app's own search.
    private func lines(_ rows: [String]) -> [String] {
        let grid = rows.map(Array.init), n = grid.count
        var lines = rows
        lines += (0..<n).map { c in String((0..<n).map { grid[$0][c] }) }
        for d in -(n - 1)...(n - 1) {
            lines.append(String((0..<n).filter { (0..<n).contains($0 + d) }.map { grid[$0][$0 + d] }))
            lines.append(String((0..<n).filter { (0..<n).contains(n - 1 - $0 + d) }
                .map { grid[$0][n - 1 - $0 + d] }))
        }
        return lines + lines.map { String($0.reversed()) }
    }

    private func count(_ word: String, in lines: [String]) -> Int {
        lines.reduce(0) { total, line in
            total + line.indices.filter { line[$0...].hasPrefix(word) }.count
        }
    }

    @Test("Every theme makes good puzzles", arguments: PuzzleSize.allCases)
    func everyThemeMakesGoodPuzzles(size: PuzzleSize) throws {
        let content = try FindAWordContent.load()
        let generator = FindAWordGenerator(blocked: content.blocked)
        for (seed, theme) in content.themes.enumerated() {
            var random = SeededRandom(state: UInt64(seed))
            let puzzle = try generator.makePuzzle(theme: theme, size: size, using: &random)
            #expect(puzzle.rows.count == size.side && puzzle.rows.allSatisfy { $0.count == size.side })
            #expect(puzzle.hidden.count == size.wordCount)
            let all = lines(puzzle.rows)
            for hidden in puzzle.hidden {
                #expect(count(hidden.word, in: all) == 1, "\(hidden.word) in \(theme.name)")
                #expect(size.directions.contains(hidden.direction))
                let read = String(hidden.cells.map { Array(puzzle.rows[$0.row])[$0.column] })
                #expect(read == hidden.word)
            }
            for rude in content.blocked {
                let allowed = puzzle.hidden.reduce(0) {
                    $0 + count(rude, in: [$1.word, String($1.word.reversed())])
                }
                #expect(count(rude, in: all) <= allowed, "\(rude) in \(theme.name)")
            }
        }
    }

    private let fruit = WordTheme(name: "Fruit", words: ["GRAPE", "MANGO", "LEMON", "PEACH", "CHERRY", "BANANA"])

    @Test func blockedLettersNeverAppearInTheFiller() throws {
        for seed in 0..<20 {
            var random = SeededRandom(state: UInt64(seed))
            let puzzle = try FindAWordGenerator(blocked: ["T"])
                .makePuzzle(theme: fruit, size: .small, using: &random)
            #expect(!puzzle.rows.joined().contains("T"))
        }
    }

    @Test func blockedWordInsideAHiddenWordIsAllowed() throws {
        var random = SeededRandom(state: 1)
        let puzzle = try FindAWordGenerator(blocked: ["RAPE"])
            .makePuzzle(theme: fruit, size: .small, using: &random)
        #expect(puzzle.hidden.contains { $0.word == "GRAPE" })
    }

    @Test func tooFewWordsIsReported() {
        var random = SeededRandom(state: 1)
        #expect(throws: FindAWordGenerator.GenerationError.notEnoughWords(theme: "Tiny")) {
            try FindAWordGenerator(blocked: [])
                .makePuzzle(theme: WordTheme(name: "Tiny", words: ["GRAPE"]), size: .small, using: &random)
        }
    }

    @Test func bundledThemesAreWellFormed() throws {
        let themes = try FindAWordContent.load().themes
        #expect(themes.count >= 20)
        #expect(Set(themes.map(\.name)).count == themes.count)
        for theme in themes {
            #expect(Set(theme.words).count == theme.words.count, "\(theme.name) repeats a word")
            for word in theme.words {
                #expect(word.wholeMatch(of: /[A-Z]{4,11}/) != nil, "\(word) in \(theme.name)")
                #expect(word != String(word.reversed()), "\(word) reads the same both ways")
            }
        }
    }
}

struct GridCellTests {
    private let start = GridCell(row: 3, column: 3)

    @Test func lineNeedsSquaresThatLineUp() {
        #expect(start.line(to: GridCell(row: 1, column: 5))
                == [start, GridCell(row: 2, column: 4), GridCell(row: 1, column: 5)])
        #expect(start.line(to: GridCell(row: 4, column: 6)) == nil)
    }

    @Test("A wobbly drag snaps to the nearest line and stays in the grid", arguments: [
        (GridCell(row: 4, column: 7), GridCell(row: 3, column: 7)),  // nearly across
        (GridCell(row: 6, column: 7), GridCell(row: 7, column: 7)),  // nearly diagonal
        (GridCell(row: 3, column: 12), GridCell(row: 3, column: 7)),  // off the edge
        (GridCell(row: 3, column: 3), GridCell(row: 3, column: 3)),  // no movement
    ])
    func dragSnaps(target: GridCell, end: GridCell) {
        let line = start.nearestLine(to: target, side: 8)
        #expect(line.first == start)
        #expect(line.last == end)
    }
}

@MainActor
final class MemoryFindAWordStore: FindAWordStoring {
    var saved: [PuzzleSize: FindAWordProgress] = [:]
    func progress(for size: PuzzleSize) throws -> FindAWordProgress { saved[size] ?? FindAWordProgress() }
    func save(_ progress: FindAWordProgress, for size: PuzzleSize) throws { saved[size] = progress }
}

@MainActor
struct FindAWordSessionTests {
    nonisolated private static let content = FindAWordContent(themes: [
        WordTheme(name: "Fruit", words: ["GRAPE", "MANGO", "LEMON", "PEACH", "CHERRY", "BANANA"]),
        WordTheme(name: "Birds", words: ["EAGLE", "ROBIN", "HERON", "PARROT", "MAGPIE", "FALCON"]),
    ], blocked: [])

    private func session(_ store: MemoryFindAWordStore) -> FindAWordSession {
        FindAWordSession(store: store, loadContent: { Self.content })
    }

    @Test func findingEveryWordFinishesThePuzzleAndCountsOnce() async throws {
        let store = MemoryFindAWordStore()
        let session = session(store)
        await session.open(.small)
        let hidden = try #require(session.puzzle?.hidden)
        #expect(!session.newPuzzleLosesProgress)

        #expect(session.select(Array(hidden[0].cells.dropLast())) == nil)
        #expect(session.select(hidden[0].cells.reversed()) == hidden[0].word)  // picked backwards
        #expect(session.select(hidden[0].cells) == nil)  // already found
        #expect(session.newPuzzleLosesProgress)
        for word in hidden.dropFirst() { #expect(session.select(word.cells) == word.word) }

        #expect(session.puzzle?.isFinished == true)
        #expect(!session.newPuzzleLosesProgress)
        #expect(store.saved[.small]?.stats == FindAWordStats(puzzlesFinished: 1, wordsFound: 6))
    }

    @Test func reopeningResumesThePuzzleAndSizesStayApart() async throws {
        let store = MemoryFindAWordStore()
        let first = session(store)
        await first.open(.small)
        let word = try #require(first.puzzle?.hidden.first)
        _ = first.select(word.cells)

        let second = session(store)
        await second.open(.small)
        #expect(second.puzzle == first.puzzle)
        #expect(second.puzzle?.found == [word.word])
        #expect(store.saved[.medium] == nil)
    }

    @Test func newPuzzleUsesAnotherTheme() async {
        let session = session(MemoryFindAWordStore())
        await session.open(.small)
        let firstTheme = session.puzzle?.themeName
        await session.startNewPuzzle()
        #expect(session.puzzle?.themeName != firstTheme)
        #expect(session.puzzle?.found.isEmpty == true)
    }

    @Test func contentThatFailsToLoadShowsAProblem() async {
        struct Broken: Error {}
        let session = FindAWordSession(store: MemoryFindAWordStore(), loadContent: { throw Broken() })
        await session.open(.small)
        #expect(session.problem?.message == "Couldn't make a new puzzle.")
    }
}

@MainActor
struct SavedDataUpgradeTests {
    /// The version already on the phone saved only `SavedProgress`; its file must open unharmed.
    @Test func existingStatsSurviveAddingFindAWord() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }  // temporary folder; iOS clears leftovers
        let file = folder.appending(path: "test.store")

        var progress = LengthProgress()
        progress.stats.wins = 7
        progress.stats.currentStreak = 3
        do {
            let old = try ModelContainer(for: SavedProgress.self,
                                         configurations: ModelConfiguration(url: file))
            try SwiftDataProgressStore(container: old).save(progress, for: .five)
        }

        let new = try ModelContainer(for: SavedProgress.self, SavedFindAWord.self, SavedPuzzle.self,
                                     configurations: ModelConfiguration(url: file))
        #expect(try SwiftDataProgressStore(container: new).progress(for: .five) == progress)

        let store = SwiftDataFindAWordStore(container: new)
        var words = FindAWordProgress()
        words.stats.wordsFound = 2
        try store.save(words, for: .large)
        #expect(try store.progress(for: .large) == words)
        #expect(try store.progress(for: .small) == FindAWordProgress())
    }
}
