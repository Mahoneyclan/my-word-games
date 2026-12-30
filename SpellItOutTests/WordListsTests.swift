// Checks the bundled word lists: right length, A–Z only, no repeats, every answer is a
// valid guess, Australian spelling, and blocklisted words kept out of the answers.
import Foundation
import Testing
@testable import SpellItOut

struct WordListsTests {
    @Test("Each list loads and its words are well formed", arguments: WordLength.allCases)
    func listsAreWellFormed(length: WordLength) throws {
        let lists = try WordLists.load(length, from: Bundle.main)
        #expect(lists.answers.count > 1000)
        #expect(lists.guesses.count > lists.answers.count)
        #expect(Set(lists.answers).count == lists.answers.count, "answers repeat")

        let wellFormed = /^[A-Z]+$/
        for word in lists.answers {
            #expect(word.count == length.rawValue, "\(word) has the wrong length")
            #expect(word.wholeMatch(of: wellFormed) != nil, "\(word) isn't plain A–Z capitals")
            #expect(lists.guesses.contains(word), "\(word) can't be typed as a guess")
        }
        for word in lists.guesses {
            #expect(word.count == length.rawValue && word.wholeMatch(of: wellFormed) != nil,
                    "bad guess word \(word)")
        }
    }

    @Test func australianSpellingIsAnAnswerAndAmericanIsOnlyAGuess() throws {
        let six = try WordLists.load(.six, from: Bundle.main)
        let five = try WordLists.load(.five, from: Bundle.main)
        #expect(six.answers.contains("COLOUR"))
        #expect(!five.answers.contains("COLOR"))
        #expect(five.isAllowedGuess("color"))
    }

    @Test func blocklistedWordsAreGuessesButNotAnswers() throws {
        let four = try WordLists.load(.four, from: Bundle.main)
        #expect(!four.answers.contains("IAMB"))
        #expect(four.isAllowedGuess("IAMB"))
    }

    /// A misspelt entry would silently leave the real word in play.
    @Test func everySensitiveWordIsAnAnswer() throws {
        let book = try WordBook.load()
        let answers = Set(book.lists.values.flatMap(\.answers))
        let sensitive = try #require(book.lists[.five]).sensitive
        #expect(!sensitive.isEmpty)
        #expect(sensitive.subtracting(answers) == [])
    }

    @Test func missingListIsReportedNotCrashed() {
        #expect(throws: WordLists.LoadError.missingFile("answers-5")) {
            try WordLists.load(.five, from: Bundle(for: BundleMarker.self))
        }
    }
}

/// Lets a test point at the test bundle, which holds no word lists.
private final class BundleMarker {}
