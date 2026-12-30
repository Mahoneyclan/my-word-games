// The grid of tiles: submitted guesses with their marks, the row being typed, and empty rows.
// New marks flip in one tile at a time; a rejected guess shakes the typing row. Tapping a
// square in the typing row selects it, outlined, so its letter can be replaced.
import SwiftUI

struct BoardView: View {
    let game: Game
    /// The typing row's squares, and which one is selected (nil when none is).
    let typed: [Character?]
    let selected: Int?
    let onSelect: (Int) -> Void
    /// Bumped by the parent each time a guess is rejected, to shake the typing row.
    let shakeCount: Int

    private let spacing: CGFloat = 6

    var body: some View {
        GeometryReader { proxy in
            let columns = CGFloat(game.length.rawValue)
            let byWidth = (proxy.size.width - spacing * (columns - 1)) / columns
            let byHeight = (proxy.size.height - spacing * 5) / CGFloat(Game.maxGuesses)
            let size = max(28, min(byWidth, byHeight, 64))
            VStack(spacing: spacing) {
                ForEach(0..<Game.maxGuesses, id: \.self) { row in
                    rowView(row, tileSize: size)
                        .modifier(ShakeEffect(shakes: row == game.guesses.count ? shakeCount : 0))
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func rowView(_ row: Int, tileSize: CGFloat) -> some View {
        let guess = row < game.guesses.count ? game.guesses[row] : nil
        let isTypingRow = row == game.guesses.count && game.status == .playing
        let letters: [Character?] = guess.map { Array($0.word) } ?? (isTypingRow ? typed : [])
        return HStack(spacing: spacing) {
            ForEach(0..<game.length.rawValue, id: \.self) { column in
                let tile = TileView(letter: column < letters.count ? letters[column] : nil,
                                    mark: guess?.marks[column],
                                    isSelected: isTypingRow && column == selected,
                                    flipDelay: Double(column) * 0.25,
                                    row: row + 1, column: column + 1)
                    .frame(width: tileSize, height: tileSize)
                if isTypingRow {
                    tile.contentShape(Rectangle())
                        .onTapGesture { onSelect(column) }
                        .accessibilityAddTraits(.isButton)
                        .accessibilityHint("Selects this square so you can change its letter")
                        .accessibilityAction { onSelect(column) }
                } else {
                    tile
                }
            }
        }
    }
}

struct TileView: View {
    let letter: Character?
    let mark: LetterMark?
    let isSelected: Bool
    let flipDelay: Double
    let row: Int
    let column: Int

    @State private var shownMark: LetterMark?
    @State private var turn: Double = 0

    init(letter: Character?, mark: LetterMark?, isSelected: Bool, flipDelay: Double,
         row: Int, column: Int) {
        self.letter = letter
        self.mark = mark
        self.isSelected = isSelected
        self.flipDelay = flipDelay
        self.row = row
        self.column = column
        _shownMark = State(initialValue: mark)  // a resumed game shows its marks without flipping
    }

    var body: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 8)
                .fill(shownMark.map(Theme.colour) ?? Color.clear)
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(shownMark == nil ? borderColour : .clear, lineWidth: isSelected ? 3 : 2)
            Text(letter.map(String.init) ?? "")
                .font(.system(size: 30, weight: .heavy, design: .rounded))
                .minimumScaleFactor(0.4)
                .foregroundStyle(shownMark == nil ? Color.primary : .white)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if let shownMark, let symbol = Theme.symbol(for: shownMark) {
                Image(systemName: symbol)
                    .font(.system(size: 9, weight: .black))
                    .foregroundStyle(.white.opacity(0.9))
                    .padding(5)
            }
        }
        .rotation3DEffect(.degrees(turn), axis: (x: 1, y: 0, z: 0))
        .scaleEffect(letter != nil && shownMark == nil ? 1.04 : 1)
        .animation(.spring(duration: 0.15), value: letter)
        .onChange(of: mark) { _, newMark in flip(to: newMark) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spokenLabel)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var borderColour: Color {
        if isSelected { return Theme.accent }
        return letter == nil ? Color(.systemGray4) : Color(.systemGray)
    }

    private var spokenLabel: String {
        var label = "Row \(row), letter \(column)"
        if let letter { label += ", \(letter)" } else { label += ", empty" }
        if let shownMark { label += ", \(Theme.spokenName(for: shownMark))" }
        return label
    }

    private func flip(to newMark: LetterMark?) {
        guard let newMark else {
            shownMark = nil
            return
        }
        withAnimation(.easeIn(duration: 0.18).delay(flipDelay)) { turn = 90 } completion: {
            shownMark = newMark
            withAnimation(.easeOut(duration: 0.18)) { turn = 0 }
        }
    }
}

/// Side-to-side shake, run once each time `shakes` goes up.
struct ShakeEffect: GeometryEffect {
    var shakes: Int
    var animatableData: CGFloat

    init(shakes: Int) {
        self.shakes = shakes
        animatableData = CGFloat(shakes)
    }

    func effectValue(size: CGSize) -> ProjectionTransform {
        ProjectionTransform(CGAffineTransform(translationX: 8 * sin(animatableData * .pi * 4), y: 0))
    }
}
