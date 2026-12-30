// One Find a Word puzzle: the letter grid, where its words are hidden and which have been
// found. Saved with the player's progress, so stored names must never change.

/// How big and how hard a puzzle is. Raw values are stored, so they must never change.
enum PuzzleSize: String, CaseIterable, Codable, Sendable {
    case small, medium, large

    static let standard: PuzzleSize = .medium

    var name: String { rawValue.capitalized }

    /// Squares along each side of the grid.
    var side: Int {
        switch self {
        case .small: 8
        case .medium: 10
        case .large: 12
        }
    }

    var wordCount: Int {
        switch self {
        case .small: 6
        case .medium: 8
        case .large: 12
        }
    }

    /// Small: across and down. Medium: diagonals too. Large: backwards and upwards as well.
    var directions: [GridDirection] {
        let forwards = [GridDirection(row: 0, column: 1), GridDirection(row: 1, column: 0)]
        let diagonals = [GridDirection(row: 1, column: 1), GridDirection(row: -1, column: 1)]
        switch self {
        case .small: return forwards
        case .medium: return forwards + diagonals
        case .large: return GridDirection.all
        }
    }
}

struct GridDirection: Codable, Hashable, Sendable {
    var row: Int
    var column: Int

    static let all: [GridDirection] = (-1...1).flatMap { row in
        (-1...1).map { GridDirection(row: row, column: $0) }
    }.filter { $0.row != 0 || $0.column != 0 }
}

struct GridCell: Codable, Hashable, Sendable {
    var row: Int
    var column: Int

    func moved(_ direction: GridDirection, by steps: Int) -> GridCell {
        GridCell(row: row + direction.row * steps, column: column + direction.column * steps)
    }

    /// The straight line of squares from here to `end`, or nil if they don't line up.
    func line(to end: GridCell) -> [GridCell]? {
        let down = end.row - row, across = end.column - column
        guard down == 0 || across == 0 || abs(down) == abs(across) else { return nil }
        let direction = GridDirection(row: down.signum(), column: across.signum())
        return (0...max(abs(down), abs(across))).map { moved(direction, by: $0) }
    }

    /// The straight line that best follows a finger dragged to `target`, kept inside the grid.
    func nearestLine(to target: GridCell, side: Int) -> [GridCell] {
        let down = target.row - row, across = target.column - column
        let steps = max(abs(down), abs(across))
        // A direction counts once it's at least half as far as the main one.
        let direction = GridDirection(row: abs(down) * 2 >= steps ? down.signum() : 0,
                                      column: abs(across) * 2 >= steps ? across.signum() : 0)
        return (0...steps).map { moved(direction, by: $0) }
            .filter { (0..<side).contains($0.row) && (0..<side).contains($0.column) }
    }
}

struct HiddenWord: Codable, Equatable, Sendable {
    var word: String
    var start: GridCell
    var direction: GridDirection

    var cells: [GridCell] { (0..<word.count).map { start.moved(direction, by: $0) } }
}

struct FindAWordPuzzle: Codable, Equatable, Sendable {
    let themeName: String
    let size: PuzzleSize
    /// One string per row, capitals only.
    let rows: [String]
    let hidden: [HiddenWord]
    /// Words found so far, in the order they were found.
    private(set) var found: [String] = []

    init(themeName: String, size: PuzzleSize, rows: [String], hidden: [HiddenWord]) {
        self.themeName = themeName
        self.size = size
        self.rows = rows
        self.hidden = hidden
    }

    var isFinished: Bool { found.count == hidden.count }

    /// Marks the word lying exactly along `cells`, in either direction, as found.
    /// Returns it, or nil if there's no new word there.
    mutating func select(_ cells: [GridCell]) -> String? {
        guard let match = hidden.first(where: { $0.cells == cells || $0.cells == cells.reversed() }),
              !found.contains(match.word) else { return nil }
        found.append(match.word)
        return match.word
    }
}
