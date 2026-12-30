// Checks the widget's numbers (daily count, midnight reset, which streak shows) and what a tap
// on the widget opens.
import Foundation
import Testing
@testable import SpellItOut

struct WidgetSummaryTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Australia/Brisbane") ?? .gmt
        return calendar
    }()

    @Test func dailyCountGoesBackToZeroAtMidnight() throws {
        let midnight = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 31)))
        let lateEvening = midnight.addingTimeInterval(-60)
        var summary = WidgetSummary()
        #expect(summary.gamesToday(at: lateEvening, calendar: calendar) == 0)
        summary.countGame(at: lateEvening, calendar: calendar)
        summary.countGame(at: lateEvening, calendar: calendar)
        #expect(summary.gamesToday(at: midnight.addingTimeInterval(-1), calendar: calendar) == 2)
        #expect(summary.gamesToday(at: midnight, calendar: calendar) == 0)
        summary.countGame(at: midnight, calendar: calendar)
        #expect(summary.gamesToday(at: midnight, calendar: calendar) == 1)
    }
}

@MainActor
final class WidgetSessionTests {
    private let suite = "widget-tests-\(UUID().uuidString)"
    private let day = Date(timeIntervalSince1970: 1_800_000_000)
    private var refreshes = 0

    deinit { UserDefaults.standard.removePersistentDomain(forName: suite) }

    private func updater() -> WidgetUpdater {
        WidgetUpdater(suiteName: suite, now: { [day] in day }, refresh: { [weak self] in self?.refreshes += 1 })
    }

    private func summary() throws -> WidgetSummary? { try WidgetSummaryStore(suiteName: suite).load() }

    private func guessSession(_ store: MemoryStore = MemoryStore()) -> GameSession {
        GameSession(store: store, loadLists: { length in
            let words = length == .four ? ["GOAL", "MISS"] : ["CRANE", "SLATE"]
            return WordLists(length: length, answers: words, guesses: Set(words))
        }, shuffle: { $0 }, widget: updater())
    }

    @Test func showsTheStreakForTheLengthLastPlayed() async throws {
        #expect(try summary() == nil)
        let session = guessSession()
        await session.open(.five, hardMode: false)
        _ = session.submit("SLATE")
        #expect(try summary()?.streak == 1)
        #expect(try summary()?.letters == 5)
        await session.open(.four, hardMode: false)
        #expect(try summary()?.streak == 0)
        #expect(try summary()?.letters == 4)
        #expect(try summary()?.gamesToday(at: day) == 1)
    }

    @Test func givingUpCountsAsPlayedAndEndsTheStreak() async throws {
        let session = guessSession()
        await session.open(.five, hardMode: false)
        _ = session.submit("SLATE")
        session.startNewGame(hardMode: false)
        _ = session.submit("SLATE")
        #expect(try summary()?.gamesToday(at: day) == 1)  // an unfinished game isn't counted yet
        let before = refreshes
        _ = session.giveUpAndStartNewGame(hardMode: false)
        #expect(try summary()?.gamesToday(at: day) == 2)
        #expect(try summary()?.streak == 0)
        #expect(refreshes > before)
    }

    @Test func aFinishedFindAWordPuzzleCountsOnce() async throws {
        let content = FindAWordContent(themes: [
            WordTheme(name: "Fruit", words: ["GRAPE", "MANGO", "LEMON", "PEACH", "CHERRY", "BANANA"]),
        ], blocked: [])
        let session = FindAWordSession(store: MemoryFindAWordStore(), loadContent: { content },
                                       widget: updater())
        await session.open(.small)
        let hidden = try #require(session.puzzle?.hidden)
        for word in hidden.dropLast() { _ = session.select(word.cells) }
        #expect(try summary() == nil)
        let last = try #require(hidden.last)
        _ = session.select(last.cells)
        #expect(try summary()?.gamesToday(at: day) == 1)
    }

    @Test func aWidgetTapResumesAnUnfinishedGame() async {
        let store = MemoryStore()
        let first = guessSession(store)
        await first.open(.five, hardMode: false)
        _ = first.submit("CRANE")
        let second = guessSession(store)
        await second.openFromWidget(.five, hardMode: false)
        #expect(second.game?.guesses.map(\.word) == ["CRANE"])
        #expect(second.stats.played == 0)
    }

    @Test func aWidgetTapAfterAFinishedGameStartsANewOne() async {
        let session = guessSession()
        await session.open(.five, hardMode: false)
        _ = session.submit("SLATE")
        await session.openFromWidget(.five, hardMode: false)
        #expect(session.game?.answer == "CRANE")
        #expect(session.game?.guesses.isEmpty == true)
        #expect(session.stats.currentStreak == 1)
    }
}
