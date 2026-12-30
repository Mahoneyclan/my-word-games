// The few numbers the home-screen widget shows, and the shared storage (App Group) the app
// writes them to and the widget reads them from. Built into both the app and the widget.
import Foundation

/// Saved as JSON, so stored names must never change.
struct WidgetSummary: Codable, Equatable, Sendable {
    /// Wins in a row at the word length last played.
    var streak = 0
    var letters = 5
    private(set) var gamesCounted = 0
    /// The day `gamesCounted` belongs to.
    private(set) var countedOn: Date?

    /// Games finished on `date`'s day: 0 once that day is over.
    func gamesToday(at date: Date, calendar: Calendar = .current) -> Int {
        guard let countedOn, calendar.isDate(countedOn, inSameDayAs: date) else { return 0 }
        return gamesCounted
    }

    mutating func countGame(at date: Date, calendar: Calendar = .current) {
        gamesCounted = gamesToday(at: date, calendar: calendar) + 1
        countedOn = date
    }
}

/// Reads and writes the summary. Permanent names: the App Group and the key.
struct WidgetSummaryStore {
    static let appGroup = "group.com.mahoney.mywordgames"
    private static let key = "widgetSummary"

    struct SharedStorageUnavailable: Error {}

    private let defaults: UserDefaults

    init(suiteName: String = appGroup) throws {
        guard let defaults = UserDefaults(suiteName: suiteName) else { throw SharedStorageUnavailable() }
        self.defaults = defaults
    }

    /// Nil until the app has saved one.
    func load() throws -> WidgetSummary? {
        guard let data = defaults.data(forKey: Self.key) else { return nil }
        return try JSONDecoder().decode(WidgetSummary.self, from: data)
    }

    func save(_ summary: WidgetSummary) throws {
        defaults.set(try JSONEncoder().encode(summary), forKey: Self.key)
    }
}

enum WidgetLink {
    static let kind = "SpellItOutStreak"
    /// What a tap on the widget sends to the app.
    static let play = URL(string: "mywordgames://play")
}
