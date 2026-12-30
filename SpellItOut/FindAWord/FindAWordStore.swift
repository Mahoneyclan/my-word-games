// Saves and loads Find a Word progress for each puzzle size with SwiftData, apart from
// Guess the Word's saved games. Behind a protocol so the session can be tested without it.
import Foundation
import SwiftData

/// Results for one puzzle size. Stored names must never change.
struct FindAWordStats: Codable, Equatable, Sendable {
    var puzzlesFinished = 0
    var wordsFound = 0
}

/// Everything kept for one puzzle size.
struct FindAWordProgress: Codable, Equatable, Sendable {
    var stats = FindAWordStats()
    /// Theme names in shuffled order, so none repeats until all have been used.
    var themeQueue = AnswerQueue()
    /// The latest puzzle, finished or not.
    var currentPuzzle: FindAWordPuzzle?
}

@MainActor
protocol FindAWordStoring {
    func progress(for size: PuzzleSize) throws -> FindAWordProgress
    func save(_ progress: FindAWordProgress, for size: PuzzleSize) throws
}

/// One saved row per puzzle size. Stored names must never change.
@Model
final class SavedFindAWord {
    @Attribute(.unique) var sizeRawValue: String
    /// `FindAWordProgress` as JSON.
    var progressData: Data

    init(sizeRawValue: String, progressData: Data) {
        self.sizeRawValue = sizeRawValue
        self.progressData = progressData
    }
}

@MainActor
final class SwiftDataFindAWordStore: FindAWordStoring {
    private let context: ModelContext

    init(container: ModelContainer) {
        context = container.mainContext
    }

    func progress(for size: PuzzleSize) throws -> FindAWordProgress {
        guard let row = try row(for: size) else { return FindAWordProgress() }  // first puzzle at this size
        return try JSONDecoder().decode(FindAWordProgress.self, from: row.progressData)
    }

    func save(_ progress: FindAWordProgress, for size: PuzzleSize) throws {
        let data = try JSONEncoder().encode(progress)
        if let row = try row(for: size) {
            row.progressData = data
        } else {
            context.insert(SavedFindAWord(sizeRawValue: size.rawValue, progressData: data))
        }
        try context.save()
    }

    private func row(for size: PuzzleSize) throws -> SavedFindAWord? {
        let raw = size.rawValue
        let descriptor = FetchDescriptor<SavedFindAWord>(
            predicate: #Predicate { $0.sizeRawValue == raw })
        return try context.fetch(descriptor).first
    }
}
