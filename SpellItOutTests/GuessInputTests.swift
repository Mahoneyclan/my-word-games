// Checks typing a guess: capitals only, stops at the word length, delete and clear, and
// selecting a square to replace its letter.
import Testing
@testable import SpellItOut

struct GuessInputTests {
    private func typed(_ word: String) -> GuessInput {
        var input = GuessInput(maxLetters: word.count)
        for character in word { input.type(character) }
        return input
    }

    @Test func typingStopsAtTheWordLengthAndIgnoresNonLetters() {
        var input = GuessInput(maxLetters: 4)
        for character in "ab1çcde" { input.type(character) }
        #expect(input.letters == "ABCD")
        #expect(input.isFull)
        input.delete()
        #expect(input.letters == "ABC")
        input.clear()
        input.delete()
        #expect(input.letters.isEmpty)
    }

    @Test func selectingASquareReplacesJustThatLetter() {
        var input = typed("CRANE")
        input.select(1)
        input.type("o")
        #expect(input.letters == "COANE")
        #expect(input.cursor == 5)  // row full again: further typing is ignored
        input.type("X")
        #expect(input.letters == "COANE")
    }

    @Test func afterFixingAnEarlierLetterTypingCarriesOnAtTheEnd() {
        var input = GuessInput(maxLetters: 5)
        input.type("C")
        input.type("R")
        input.select(0)
        input.type("T")
        #expect(input.cursor == 2)
        input.type("A")
        #expect(input.letters == "TRA")
    }

    @Test func deleteClearsTheSelectedSquareThenStepsBack() {
        var input = typed("CRANE")
        input.select(2)
        input.delete()
        #expect(input.slots == ["C", "R", nil, "N", "E"])
        #expect(!input.isFull)
        #expect(input.letters.count == 4)  // a gap makes the guess too short to submit
        input.delete()
        #expect(input.slots == ["C", nil, nil, "N", "E"])
        #expect(input.cursor == 1)
        input.type("L")
        #expect(input.cursor == 2)  // the next empty square
    }

    @Test func clearResetsTheSelectionAndOutOfRangeIsIgnored() {
        var input = typed("CRANE")
        input.select(9)
        #expect(input.cursor == 5)
        input.select(3)
        input.clear()
        #expect(input.cursor == 0)
        #expect(input.letters.isEmpty)
    }
}
