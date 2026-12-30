// Saves and loads the player's progress for each word length (stats, answer order and the
// game in progress) with SwiftData. Behind a protocol so game logic can be tested without it.
import Foundation
import SwiftData

/// Everything kept for one word length.
struct LengthProgress: Codable, Equatable, Sendable {
    var stats = Stats()
    var queue = AnswerQueue()
    /// The latest game, finished or not. Kept after it ends so the result still shows.
    var currentGame: Game?
}

@MainActor
protocol ProgressStoring {
    func progress(for length: WordLength) throws -> LengthProgress
    func save(_ progress: LengthProgress, for length: WordLength) throws
}

/// One saved row per word length. Stored names must never change.
@Model
final class SavedProgress {
    @Attribute(.unique) var lengthRawValue: Int
    /// `LengthProgress` as JSON, so its shape can grow (new fields with defaults) without a migration.
    var progressData: Data

    init(lengthRawValue: Int, progressData: Data) {
        self.lengthRawValue = lengthRawValue
        self.progressData = progressData
    }
}

@MainActor
final class SwiftDataProgressStore: ProgressStoring {
    private let context: ModelContext

    init(container: ModelContainer) {
        context = container.mainContext
    }

    func progress(for length: WordLength) throws -> LengthProgress {
        guard let row = try row(for: length) else { return LengthProgress() }  // first game at this length
        return try JSONDecoder().decode(LengthProgress.self, from: row.progressData)
    }

    func save(_ progress: LengthProgress, for length: WordLength) throws {
        let data = try JSONEncoder().encode(progress)
        if let row = try row(for: length) {
            row.progressData = data
        } else {
            context.insert(SavedProgress(lengthRawValue: length.rawValue, progressData: data))
        }
        try context.save()
    }

    private func row(for length: WordLength) throws -> SavedProgress? {
        let raw = length.rawValue
        let descriptor = FetchDescriptor<SavedProgress>(
            predicate: #Predicate { $0.lengthRawValue == raw })
        return try context.fetch(descriptor).first
    }
}
