// Checks a game's rules: winning, losing, rejected guesses, hard mode and keyboard colours.
import Testing
@testable import SpellItOut

struct GameTests {
    private let lists = WordLists(
        length: .five,
        answers: ["CRANE"],
        guesses: ["CRANE", "SLATE", "PLUMB", "TRACE", "BRAVE", "CRATE", "AROSE", "GRACE",
                  "BLAST", "FIGHT", "DOUGH", "WHIRL", "SPARE"]
    )

    private func game(answer: String = "CRANE", hardMode: Bool = false) -> Game {
        Game(answer: answer, length: .five, hardMode: hardMode)
    }

    @Test func rightWordWins() throws {
        var game = game()
        try game.submit("slate", allowed: lists)
        #expect(game.status == .playing)
        try game.submit("crane", allowed: lists)
        #expect(game.status == .won)
        #expect(game.guesses.count == 2)
    }

    @Test func sixMissesLose() throws {
        var game = game()
        for word in ["SLATE", "PLUMB", "BLAST", "FIGHT", "DOUGH", "WHIRL"] {
            try game.submit(word, allowed: lists)
        }
        #expect(game.status == .lost)
        #expect(throws: Game.Rejection.gameOver) { try game.submit("CRANE", allowed: lists) }
    }

    @Test func winOnTheLastTryIsAWin() throws {
        var game = game()
        for word in ["SLATE", "PLUMB", "BLAST", "FIGHT", "DOUGH", "CRANE"] {
            try game.submit(word, allowed: lists)
        }
        #expect(game.status == .won)
    }

    @Test("Rejected guesses don't use up a try", arguments: [
        ("CRAN", Game.Rejection.wrongLength),
        ("CRANES", Game.Rejection.wrongLength),
        ("ZZZZZ", Game.Rejection.notInWordList),
    ])
    func rejectedGuess(word: String, expected: Game.Rejection) {
        var game = game()
        #expect(throws: expected) { try game.submit(word, allowed: lists) }
        #expect(game.guesses.isEmpty)
    }

    @Test func hardModeKeepsRightPlaceLetters() throws {
        var game = game(hardMode: true)
        try game.submit("TRACE", allowed: lists)  // R, A, E right place; C wrong place
        #expect(throws: Game.Rejection.hardMode(.letterMustBeAt(letter: "A", position: 3))) {
            try game.submit("AROSE", allowed: lists)  // R kept, but A moved off place 3
        }
        try game.submit("GRACE", allowed: lists)  // keeps R, A, E and includes C
        #expect(game.guesses.count == 2)
    }

    @Test func hardModeRequiresFoundLetters() throws {
        var game = game(hardMode: true)
        try game.submit("SLATE", allowed: lists)  // A, E right place; nothing else found
        try game.submit("SPARE", allowed: lists)  // R found in wrong place
        #expect(throws: Game.Rejection.hardMode(.mustContain(letter: "R"))) {
            try game.submit("SLATE", allowed: lists)
        }
    }

    @Test func hardModeOffAllowsAnything() throws {
        var game = game(hardMode: false)
        try game.submit("TRACE", allowed: lists)
        try game.submit("PLUMB", allowed: lists)
        #expect(game.guesses.count == 2)
    }

    @Test func keyboardShowsBestMarkPerLetter() throws {
        var game = game()
        try game.submit("TRACE", allowed: lists)  // C wrong place
        try game.submit("CRATE", allowed: lists)  // C right place
        let keys = game.keyboardMarks
        #expect(keys["C"] == .correct)
        #expect(keys["T"] == .absent)
        #expect(keys["Z"] == nil)
    }
}
