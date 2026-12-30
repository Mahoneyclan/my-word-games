// Loads the bundled word lists: the answers the game picks from and the words a guess may be.
// The lists are made by tools/make_wordlists.py from SCOWL (see README "Licence").
import Foundation

/// How many letters a game uses. Raw values are stored, so they must never change.
enum WordLength: Int, CaseIterable, Codable, Sendable {
    case four = 4
    case five = 5
    case six = 6

    static let standard: WordLength = .five
}

/// The answer list and the allowed-guess list for one word length.
struct WordLists: Sendable {
    let length: WordLength
    /// Common words the game picks answers from, in file order (alphabetical).
    let answers: [String]
    /// Every word accepted as a guess. Always includes all the answers.
    let guesses: Set<String>
    /// Answers used only when "Include sensitive words" is on. May hold words of other lengths.
    var sensitive: Set<String> = []

    /// The answers to pass over, given the setting.
    func skipped(includeSensitive: Bool) -> Set<String> { includeSensitive ? [] : sensitive }

    enum LoadError: Error, Equatable {
        case missingFile(String)
    }

    /// Reads the lists for `length` from `bundle`. File work: call it off the main thread.
    static func load(_ length: WordLength, from bundle: Bundle = .main) throws -> WordLists {
        let answers = try readWords("answers-\(length.rawValue)", from: bundle)
        let guesses = try readWords("guesses-\(length.rawValue)", from: bundle)
        let sensitive = try readWords("sensitive-words", from: bundle)
        return WordLists(length: length, answers: answers, guesses: Set(guesses), sensitive: Set(sensitive))
    }

    func isAllowedGuess(_ word: String) -> Bool {
        guesses.contains(word.uppercased())
    }

    private static func readWords(_ name: String, from bundle: Bundle) throws -> [String] {
        guard let url = bundle.url(forResource: name, withExtension: "txt") else {
            throw LoadError.missingFile(name)
        }
        let text = try String(contentsOf: url, encoding: .utf8)
        return text.split(whereSeparator: \.isNewline).map(String.init)
    }
}
