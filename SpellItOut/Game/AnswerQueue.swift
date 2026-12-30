// Picks answers in a shuffled order so none repeats until every answer has been used,
// then reshuffles. Saved with the player's progress, so stored names must never change.

struct AnswerQueue: Codable, Equatable, Sendable {
    /// Answers not yet used this round. The next answer is taken from the end.
    private(set) var remaining: [String] = []

    /// The next answer that isn't in `skipped`, or nil if there's none. `shuffle` is swappable for tests.
    mutating func next(from answers: [String], skipping skipped: Set<String> = [],
                       shuffle: ([String]) -> [String] = { $0.shuffled() }) -> String? {
        // Drop words no longer in the list (e.g. after the blocklist changed).
        let current = Set(answers)
        remaining.removeAll { !current.contains($0) }
        guard !current.isSubset(of: skipped) else { return nil }
        while true {
            if remaining.isEmpty { remaining = shuffle(answers) }
            guard let answer = remaining.popLast() else { return nil }
            if !skipped.contains(answer) { return answer }
        }
    }
}
