// Checks the shared result: the heading, the score, hard mode's star, and squares with no letters.
import Testing
@testable import SpellItOut

struct ShareTextTests {
    private let lists = WordLists(length: .five, answers: ["CRANE"],
                                  guesses: ["CRANE", "SLATE", "PLUMB", "BLAST", "FIGHT",
                                            "DOUGH", "WHIRL", "TRACE"])

    private func played(_ words: [String], hardMode: Bool = false) throws -> Game {
        var game = Game(answer: "CRANE", length: .five, hardMode: hardMode)
        for word in words { try game.submit(word, allowed: lists) }
        return game
    }

    @Test func aWinShowsTheGuessCountAndOneRowPerGuess() throws {
        let game = try played(["SLATE", "TRACE", "CRANE"])
        #expect(ShareText.make(for: game) == """
            My Word Games · 5 letters · 3/6
            ⬜⬜🟦⬜🟦
            ⬜🟦🟦🟧🟦
            🟦🟦🟦🟦🟦
            """)
    }

    @Test func aLossShowsXWithoutTheAnswer() throws {
        let game = try played(["SLATE", "PLUMB", "BLAST", "FIGHT", "DOUGH", "WHIRL"])
        let text = try #require(ShareText.make(for: game))
        #expect(text.hasPrefix("My Word Games · 5 letters · X/6\n"))
        #expect(text.split(separator: "\n").count == 7)
        #expect(!text.contains("CRANE"))
    }

    @Test func hardModeAddsAStar() throws {
        let game = try played(["CRANE"], hardMode: true)
        #expect(ShareText.make(for: game) == "My Word Games · 5 letters · 1/6*\n🟦🟦🟦🟦🟦")
    }

    @Test func nothingToShareWhileStillPlaying() throws {
        #expect(ShareText.make(for: try played(["SLATE"])) == nil)
    }
}
