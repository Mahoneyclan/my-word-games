// The letters typed for the current guess, before it's submitted. One slot per square, plus
// the selected square: tapping a square selects it so its letter can be replaced.

struct GuessInput: Equatable, Sendable {
    let maxLetters: Int
    private(set) var slots: [Character?]
    /// The square the next letter goes into. Equal to `maxLetters` when the row is full and
    /// nothing is selected, so further typing is ignored.
    private(set) var cursor = 0

    init(maxLetters: Int) {
        self.maxLetters = maxLetters
        slots = Array(repeating: nil, count: maxLetters)
    }

    /// The typed letters with any gaps left out, so a guess with a gap is too short to submit.
    var letters: String { String(slots.compactMap { $0 }) }

    var isFull: Bool { !slots.contains(nil) }

    /// Selects a square so the next letter replaces it.
    mutating func select(_ index: Int) {
        guard slots.indices.contains(index) else { return }
        cursor = index
    }

    /// Puts a capital letter A–Z in the selected square, then moves to the next empty square
    /// (after it first, then from the start). Ignored when nothing is selected or it isn't a letter.
    mutating func type(_ letter: Character) {
        guard slots.indices.contains(cursor), letter.isASCII, letter.isLetter else { return }
        slots[cursor] = Character(letter.uppercased())
        let after = slots.indices.dropFirst(cursor + 1).first { slots[$0] == nil }
        cursor = after ?? slots.firstIndex(of: nil) ?? maxLetters
    }

    /// Clears the selected square, or if it's empty, steps back one square and clears that.
    mutating func delete() {
        if slots.indices.contains(cursor), slots[cursor] != nil {
            slots[cursor] = nil
        } else if cursor > 0 {
            cursor -= 1
            slots[cursor] = nil
        }
    }

    mutating func clear() {
        slots = Array(repeating: nil, count: maxLetters)
        cursor = 0
    }
}
