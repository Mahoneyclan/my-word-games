// All the bundled word lists together, for the games that use words of several lengths.
import Foundation

struct WordBook: Sendable {
    let lists: [WordLength: WordLists]
    /// The "Include sensitive words" setting.
    var includesSensitive = false

    /// File work: call it off the main thread.
    static func load(from bundle: Bundle = .main) throws -> WordBook {
        var lists: [WordLength: WordLists] = [:]
        for length in WordLength.allCases { lists[length] = try WordLists.load(length, from: bundle) }
        return WordBook(lists: lists)
    }

    /// The common words of one length, without sensitive ones unless they're included.
    func common(_ length: WordLength) -> [String] {
        let skipped = skipped(length)
        return (lists[length]?.answers ?? []).filter { !skipped.contains($0) }
    }

    /// The next common word to build a puzzle from.
    func nextStart(_ length: WordLength, queue: inout AnswerQueue) -> String? {
        queue.next(from: lists[length]?.answers ?? [], skipping: skipped(length))
    }

    /// Every word of one length that hints may suggest.
    func suggestible(_ length: WordLength) -> Set<String> {
        (lists[length]?.guesses ?? []).subtracting(skipped(length))
    }

    private func skipped(_ length: WordLength) -> Set<String> {
        lists[length]?.skipped(includeSensitive: includesSensitive) ?? []
    }

    func isWord(_ word: String) -> Bool {
        guard let length = WordLength(rawValue: word.count) else { return false }
        return lists[length]?.isAllowedGuess(word) ?? false
    }
}
