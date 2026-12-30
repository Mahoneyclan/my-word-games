// Loads what Find a Word puzzles are made from: the themed word lists and the rude words
// that must not turn up by accident among the filler letters.
import Foundation

struct WordTheme: Equatable, Sendable {
    let name: String
    let words: [String]
}

struct FindAWordContent: Sendable {
    let themes: [WordTheme]
    let blocked: [String]

    enum LoadError: Error, Equatable {
        case missingFile(String)
        case badLine(String)
    }

    /// Reads both files from `bundle`. File work: call it off the main thread.
    static func load(from bundle: Bundle = .main) throws -> FindAWordContent {
        let blocked = try text("find-a-word-blocked", from: bundle)
        return FindAWordContent(themes: try parseThemes(try text("find-a-word-themes", from: bundle)),
                                blocked: blocked.split(whereSeparator: \.isWhitespace).map(String.init))
    }

    /// One theme per line: "Name: WORD WORD WORD".
    static func parseThemes(_ text: String) throws -> [WordTheme] {
        try text.split(whereSeparator: \.isNewline).map { line in
            let parts = line.split(separator: ":")
            guard parts.count == 2 else { throw LoadError.badLine(String(line)) }
            return WordTheme(name: String(parts[0]), words: parts[1].split(separator: " ").map(String.init))
        }
    }

    private static func text(_ name: String, from bundle: Bundle) throws -> String {
        guard let url = bundle.url(forResource: name, withExtension: "txt") else {
            throw LoadError.missingFile(name)
        }
        return try String(contentsOf: url, encoding: .utf8)
    }
}
