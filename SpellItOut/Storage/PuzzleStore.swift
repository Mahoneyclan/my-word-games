// Saves and loads progress for Make a Word and Change a Word with SwiftData, one row per
// game. Behind a protocol so the sessions can be tested without it.
import Foundation
import SwiftData

@MainActor
protocol PuzzleStoring {
    /// Nil if nothing has been saved under `key`.
    func load<Progress: Decodable>(_ type: Progress.Type, for key: String) throws -> Progress?
    func save(_ progress: some Encodable, for key: String) throws
}

/// One saved row per game. Stored names must never change.
@Model
final class SavedPuzzle {
    @Attribute(.unique) var gameKey: String
    /// The game's progress as JSON, so its shape can grow without a migration.
    var progressData: Data

    init(gameKey: String, progressData: Data) {
        self.gameKey = gameKey
        self.progressData = progressData
    }
}

@MainActor
final class SwiftDataPuzzleStore: PuzzleStoring {
    /// Kept, not just its context: a context crashes once its container is gone.
    private let container: ModelContainer
    private var context: ModelContext { container.mainContext }

    init(container: ModelContainer) {
        self.container = container
    }

    func load<Progress: Decodable>(_ type: Progress.Type, for key: String) throws -> Progress? {
        guard let row = try row(for: key) else { return nil }
        return try JSONDecoder().decode(type, from: row.progressData)
    }

    func save(_ progress: some Encodable, for key: String) throws {
        let data = try JSONEncoder().encode(progress)
        if let row = try row(for: key) {
            row.progressData = data
        } else {
            context.insert(SavedPuzzle(gameKey: key, progressData: data))
        }
        try context.save()
    }

    private func row(for key: String) throws -> SavedPuzzle? {
        try context.fetch(FetchDescriptor<SavedPuzzle>(predicate: #Predicate { $0.gameKey == key })).first
    }
}
