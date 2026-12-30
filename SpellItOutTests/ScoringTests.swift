// Checks letter marking against hand-worked cases, especially repeated letters.
import Testing
@testable import SpellItOut

struct ScoringTests {
    // C = right place, P = in the word elsewhere, . = not in the word.
    @Test("Marks match hand-worked cases", arguments: [
        ("CRANE", "CRANE", "CCCCC"),
        ("PLUMB", "CRANE", "....."),
        ("NACRE", "CRANE", "PPPPC"),
        // Repeated letters in the guess, one in the answer: only one gets marked.
        ("SPEED", "ABIDE", "..P.P"),
        ("EERIE", "THREE", "P.C.C"),
        ("LLAMA", "HELLO", "PP..."),
        // Right-place match takes priority over an earlier wrong-place copy.
        ("OOZES", "HOTEL", ".C.C."),
        ("ALLEY", "HELLO", ".PCP."),
        // Repeated letters in the answer, one in the guess.
        ("BLAME", "LLAMA", ".CCC."),
        // Four-letter and six-letter words work the same way.
        ("TOOT", "OTTO", "PPPP"),
        ("BANANA", "ANANAS", ".PPPPP"),
    ])
    func marks(guess: String, answer: String, expected: String) {
        let symbols = Scoring.marks(guess: guess, answer: answer).map { mark -> Character in
            switch mark {
            case .correct: "C"
            case .present: "P"
            case .absent: "."
            }
        }
        #expect(String(symbols) == expected)
    }
}
