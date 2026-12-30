// Runs Find a Word for the screens: opens a puzzle size (resuming its saved puzzle or making
// a new one), takes selections, counts results and saves after every change.
import Foundation
import Observation

@MainActor
@Observable
final class FindAWordSession {
    typealias PuzzleMaker = @Sendable (FindAWordContent, WordTheme, PuzzleSize) async throws -> FindAWordPuzzle

    private(set) var size: PuzzleSize = .standard
    private(set) var progress = FindAWordProgress()
    /// A plain message when something went wrong, with technical detail for "Details".
    private(set) var problem: (message: String, detail: String)?

    private let store: any FindAWordStoring
    private let loadContent: @Sendable () async throws -> FindAWordContent
    private let makePuzzle: PuzzleMaker
    private let widget: (any WidgetUpdating)?
    private var content: FindAWordContent?
    private var isMakingPuzzle = false

    var puzzle: FindAWordPuzzle? { progress.currentPuzzle }

    /// True when a new puzzle would throw away words already found.
    var newPuzzleLosesProgress: Bool {
        guard let puzzle else { return false }
        return !puzzle.isFinished && !puzzle.found.isEmpty
    }

    init(store: any FindAWordStoring,
         loadContent: @escaping @Sendable () async throws -> FindAWordContent,
         makePuzzle: @escaping PuzzleMaker = { content, theme, size in
             var random = SystemRandomNumberGenerator()
             return try FindAWordGenerator(blocked: content.blocked)
                 .makePuzzle(theme: theme, size: size, using: &random)
         },
         widget: (any WidgetUpdating)? = nil) {
        self.store = store
        self.loadContent = loadContent
        self.makePuzzle = makePuzzle
        self.widget = widget
    }

    /// Switches to `newSize`: resumes its saved puzzle, or makes one if there's none.
    func open(_ newSize: PuzzleSize) async {
        guard !isMakingPuzzle else { return }
        problem = nil
        do {
            progress = try store.progress(for: newSize)
            size = newSize
        } catch {
            report("Couldn't open your saved puzzle.", error)
            return
        }
        if puzzle == nil { await startNewPuzzle() }
    }

    /// Replaces the current puzzle with a new one on the next theme.
    func startNewPuzzle() async {
        guard !isMakingPuzzle else { return }  // a second tap while one is being made
        isMakingPuzzle = true
        defer { isMakingPuzzle = false }
        do {
            let content = try await loadedContent()
            var next = progress
            let name = next.themeQueue.next(from: content.themes.map(\.name))
            guard let theme = content.themes.first(where: { $0.name == name }) else {
                problem = ("No puzzle themes are available.", "The theme list is empty.")
                return
            }
            next.currentPuzzle = try await makePuzzle(content, theme, size)
            progress = next
            save()
        } catch {
            report("Couldn't make a new puzzle.", error)
        }
    }

    /// Tries the squares the player picked. Returns the word if they found a new one.
    func select(_ cells: [GridCell]) -> String? {
        guard let word = progress.currentPuzzle?.select(cells) else { return nil }
        progress.stats.wordsFound += 1
        if puzzle?.isFinished == true {
            progress.stats.puzzlesFinished += 1
            widget?.countFinishedGame()
        }
        save()
        return word
    }

    private func loadedContent() async throws -> FindAWordContent {
        if let content { return content }
        let loaded = try await loadContent()
        content = loaded
        return loaded
    }

    private func save() {
        do {
            try store.save(progress, for: size)
        } catch {
            report("Couldn't save your puzzle. Your progress may not be kept.", error)
        }
    }

    private func report(_ message: String, _ error: any Error) {
        problem = (message, String(describing: error))
    }
}
