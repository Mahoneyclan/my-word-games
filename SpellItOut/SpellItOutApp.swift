// The app's entry point: sets up saved progress (SwiftData), a session for each game, and the optional coffees.
import SwiftData
import SwiftUI

@main
struct SpellItOutApp: App {
    private let container: ModelContainer?
    private let sessions: Sessions?
    private let startupError: String?
    @State private var coffees = CoffeeStore.forThisLaunch()

    private struct Sessions {
        let guess: GameSession
        let find: FindAWordSession
        let make: MakeAWordSession
        let change: ChangeAWordSession
    }

    init() {
        do {
            let container = try ModelContainer(
                for: SavedProgress.self, SavedFindAWord.self, SavedPuzzle.self,
                configurations: Self.storage)
            let widget = WidgetUpdater()
            let sensitive = { UserDefaults.standard.bool(forKey: SettingsKey.includeSensitiveWords) }
            self.container = container
            let puzzleStore = SwiftDataPuzzleStore(container: container)
            sessions = Sessions(
                guess: GameSession(store: SwiftDataProgressStore(container: container),
                                   loadLists: { length in try WordLists.load(length) }, widget: widget,
                                   includesSensitive: sensitive),
                find: FindAWordSession(store: SwiftDataFindAWordStore(container: container),
                                       loadContent: { try FindAWordContent.load() }, widget: widget),
                make: MakeAWordSession(store: puzzleStore, loadBook: { try WordBook.load() }, widget: widget,
                                       includesSensitive: sensitive),
                change: ChangeAWordSession(store: puzzleStore, loadBook: { try WordBook.load() }, widget: widget,
                                           includesSensitive: sensitive))
            startupError = nil
        } catch {
            container = nil
            sessions = nil
            startupError = String(describing: error)
        }
    }

    /// `.none` keeps saved games in the app's own folder. The default would move them to the
    /// App Group shared with the widget, and existing stats would seem lost.
    private static var storage: ModelConfiguration {
        #if DEBUG
        // The UI test starts with no saved games and leaves none behind.
        if CommandLine.arguments.contains("-uiTestFreshGames") {
            return ModelConfiguration(isStoredInMemoryOnly: true)
        }
        #endif
        return ModelConfiguration(groupContainer: .none)
    }

    var body: some Scene {
        WindowGroup {
            if let sessions {
                ContentView(guessSession: sessions.guess, findSession: sessions.find,
                            makeSession: sessions.make, changeSession: sessions.change)
                    .environment(coffees)
                    .task { await coffees.finishLatePurchases() }
            } else {
                ContentUnavailableView("My Word Games couldn't open its saved games",
                                       systemImage: "exclamationmark.triangle",
                                       description: Text("Details: \(startupError ?? "unknown")"))
            }
        }
    }
}
