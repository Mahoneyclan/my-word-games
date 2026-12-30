// Makes a Find a Word puzzle: picks words from a theme, hides them in the grid and fills the
// gaps. A grid is thrown away and remade if a rude word appears or a hidden word appears twice.

struct FindAWordGenerator: Sendable {
    let blocked: [String]

    enum GenerationError: Error, Equatable {
        case notEnoughWords(theme: String)
        case noGoodGrid(theme: String)
    }

    /// Most grids pass within a few goes; this only stops an impossible theme looping forever.
    private static let maxAttempts = 500
    /// Common letters appear more often, so the hidden words don't stand out.
    private static let filler = Array("EEEEAAAAIIIOOOUUTTTNNNRRRSSSLLLDDCCMMPPBBGGHHFWYKVJXQZ")

    private typealias Grid = [[Character?]]

    func makePuzzle(theme: WordTheme, size: PuzzleSize,
                    using random: inout some RandomNumberGenerator) throws -> FindAWordPuzzle {
        for _ in 0..<Self.maxAttempts {
            let words = try pickWords(theme, size: size, using: &random)
            guard let (grid, hidden) = hide(words, size: size, using: &random) else { continue }
            let letters = grid.map { row in
                row.map { $0 ?? Self.filler[Int.random(in: 0..<Self.filler.count, using: &random)] }
            }
            guard isGood(letters, hidden: hidden) else { continue }
            return FindAWordPuzzle(themeName: theme.name, size: size,
                                   rows: letters.map { String($0) },
                                   hidden: hidden.sorted { $0.word < $1.word })
        }
        throw GenerationError.noGoodGrid(theme: theme.name)
    }

    /// Random words that fit, none of them inside another (such as SEAL and SEALION).
    private func pickWords(_ theme: WordTheme, size: PuzzleSize,
                           using random: inout some RandomNumberGenerator) throws -> [String] {
        var picked: [String] = []
        for word in theme.words.shuffled(using: &random) where word.count < size.side {
            let backwards = String(word.reversed())
            let overlaps = picked.contains {
                $0.contains(word) || $0.contains(backwards)
                    || word.contains($0) || backwards.contains($0)
            }
            if !overlaps { picked.append(word) }
            if picked.count == size.wordCount { return picked }
        }
        throw GenerationError.notEnoughWords(theme: theme.name)
    }

    /// Places every word, longest first, or returns nil if one doesn't fit.
    private func hide(_ words: [String], size: PuzzleSize,
                      using random: inout some RandomNumberGenerator) -> (Grid, [HiddenWord])? {
        var grid = Grid(repeating: Array(repeating: nil, count: size.side), count: size.side)
        var hidden: [HiddenWord] = []
        let starts = Self.allCells(side: size.side)
        for word in words.sorted(by: { $0.count > $1.count }) {
            let letters = Array(word)
            var place: HiddenWord?
            search: for direction in size.directions.shuffled(using: &random) {
                for start in starts.shuffled(using: &random) {
                    let candidate = HiddenWord(word: word, start: start, direction: direction)
                    if fits(candidate.cells, letters, in: grid) {
                        place = candidate
                        break search
                    }
                }
            }
            guard let place else { return nil }
            for (cell, letter) in zip(place.cells, letters) { grid[cell.row][cell.column] = letter }
            hidden.append(place)
        }
        return (grid, hidden)
    }

    private func fits(_ cells: [GridCell], _ letters: [Character], in grid: Grid) -> Bool {
        zip(cells, letters).allSatisfy { cell, letter in
            guard grid.indices.contains(cell.row), grid.indices.contains(cell.column) else { return false }
            let current = grid[cell.row][cell.column]
            return current == nil || current == letter
        }
    }

    private func isGood(_ letters: [[Character]], hidden: [HiddenWord]) -> Bool {
        let hiddenOnce = hidden.allSatisfy { Self.occurrences(of: $0.word, in: letters).count == 1 }
        guard hiddenOnce else { return false }
        let wordCells = hidden.map { Set($0.cells) }
        return blocked.allSatisfy { rude in
            // Fine inside one hidden word (GRAPE, COCKATOO); not fine anywhere else.
            Self.occurrences(of: rude, in: letters).allSatisfy { cells in
                wordCells.contains { $0.isSuperset(of: cells) }
            }
        }
    }

    /// Everywhere `word` can be read in the grid, in all eight directions.
    private static func occurrences(of word: String, in letters: [[Character]]) -> [[GridCell]] {
        let wanted = Array(word)
        guard let first = wanted.first else { return [] }
        var results: [[GridCell]] = []
        for start in allCells(side: letters.count) where letters[start.row][start.column] == first {
            for direction in GridDirection.all {
                let end = start.moved(direction, by: wanted.count - 1)
                guard letters.indices.contains(end.row), letters.indices.contains(end.column) else { continue }
                let cells = wanted.indices.map { start.moved(direction, by: $0) }
                if zip(cells, wanted).allSatisfy({ letters[$0.row][$0.column] == $1 }) {
                    results.append(cells)
                }
            }
        }
        return results
    }

    private static func allCells(side: Int) -> [GridCell] {
        (0..<side).flatMap { row in (0..<side).map { GridCell(row: row, column: $0) } }
    }
}
