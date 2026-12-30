// Find a Word's letter grid. Drag along a word, or tap its first and last letters. Found words
// keep a coloured band behind their letters.
import SwiftUI

struct LetterGridView: View {
    let puzzle: FindAWordPuzzle
    /// Called with the picked squares when a drag or a second tap finishes a line.
    let onPick: ([GridCell]) -> Void

    /// Clears itself when a drag ends or is interrupted.
    @GestureState private var dragLine: [GridCell] = []
    @State private var firstTap: GridCell?

    private var side: Int { puzzle.size.side }

    var body: some View {
        GeometryReader { proxy in
            let cellSize = min(proxy.size.width, proxy.size.height) / CGFloat(side)
            ZStack(alignment: .topLeading) {
                ForEach(Array(puzzle.found.enumerated()), id: \.element) { index, word in
                    if let hidden = puzzle.hidden.first(where: { $0.word == word }) {
                        band(hidden.cells, cellSize: cellSize,
                             colour: Theme.bands[index % Theme.bands.count].opacity(0.45))
                    }
                }
                band(dragLine.isEmpty ? [firstTap].compactMap { $0 } : dragLine,
                     cellSize: cellSize, colour: Theme.accent.opacity(0.4))
                letters(cellSize: cellSize)
            }
            .frame(width: cellSize * CGFloat(side), height: cellSize * CGFloat(side))
            .contentShape(Rectangle())
            .gesture(drag(cellSize: cellSize))
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .aspectRatio(1, contentMode: .fit)
        .onChange(of: puzzle.rows) { firstTap = nil }
    }

    private func letters(cellSize: CGFloat) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(puzzle.rows.enumerated()), id: \.offset) { row, text in
                HStack(spacing: 0) {
                    ForEach(Array(text.enumerated()), id: \.offset) { column, letter in
                        let cell = GridCell(row: row, column: column)
                        Text(String(letter))
                            .font(.system(size: cellSize * 0.6, weight: .bold, design: .rounded))
                            .frame(width: cellSize, height: cellSize)
                            .accessibilityLabel("\(String(letter)), row \(row + 1), column \(column + 1)")
                            .accessibilityAddTraits(firstTap == cell ? [.isButton, .isSelected] : .isButton)
                            .accessibilityHint("Pick a word's first letter, then its last")
                            .accessibilityAction { tap(cell) }
                    }
                }
            }
        }
    }

    private func band(_ cells: [GridCell], cellSize: CGFloat, colour: Color) -> some View {
        Path { path in
            guard let first = cells.first, let last = cells.last else { return }
            path.move(to: centre(first, cellSize))
            path.addLine(to: centre(last, cellSize))
        }
        .stroke(colour, style: StrokeStyle(lineWidth: cellSize * 0.8, lineCap: .round))
        .accessibilityHidden(true)
    }

    private func centre(_ cell: GridCell, _ cellSize: CGFloat) -> CGPoint {
        CGPoint(x: (CGFloat(cell.column) + 0.5) * cellSize, y: (CGFloat(cell.row) + 0.5) * cellSize)
    }

    private func drag(cellSize: CGFloat) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .updating($dragLine) { value, current, _ in
                current = line(value, cellSize: cellSize)
            }
            .onEnded { value in
                let line = line(value, cellSize: cellSize)
                if line.count > 1 {
                    firstTap = nil
                    onPick(line)
                } else if let cell = line.first {
                    tap(cell)
                }
            }
    }

    private func line(_ value: DragGesture.Value, cellSize: CGFloat) -> [GridCell] {
        func cell(_ point: CGPoint) -> GridCell {
            GridCell(row: Int((point.y / cellSize).rounded(.down)),
                     column: Int((point.x / cellSize).rounded(.down)))
        }
        return cell(value.startLocation).nearestLine(to: cell(value.location), side: side)
    }

    /// First tap marks a square; a second one in line with it picks the squares between.
    private func tap(_ cell: GridCell) {
        guard !puzzle.isFinished, let start = firstTap else {
            firstTap = puzzle.isFinished ? nil : cell
            return
        }
        if start == cell {
            firstTap = nil
        } else if let line = start.line(to: cell) {
            firstTap = nil
            onPick(line)
        } else {
            firstTap = cell  // not in line, so start again from here
        }
    }
}
