// Keeps the home-screen widget's numbers up to date as games are played. Behind a protocol so
// the sessions don't depend on WidgetKit.
import Foundation
import os
import WidgetKit

@MainActor
protocol WidgetUpdating {
    func showStreak(_ streak: Int, letters: Int)
    func countFinishedGame()
}

@MainActor
struct WidgetUpdater: WidgetUpdating {
    private static let log = Logger(subsystem: "com.mahoney.mywordgames", category: "widget")

    var suiteName = WidgetSummaryStore.appGroup
    var now: () -> Date = { .now }
    var refresh: () -> Void = { WidgetCenter.shared.reloadTimelines(ofKind: WidgetLink.kind) }

    func showStreak(_ streak: Int, letters: Int) {
        update {
            $0.streak = streak
            $0.letters = letters
        }
    }

    func countFinishedGame() {
        update { $0.countGame(at: now()) }
    }

    /// A widget problem is logged, not shown: the game and its saved stats aren't affected.
    private func update(_ change: (inout WidgetSummary) -> Void) {
        do {
            let store = try WidgetSummaryStore(suiteName: suiteName)
            let old = try store.load()
            var summary = old ?? WidgetSummary()
            change(&summary)
            guard summary != old else { return }
            try store.save(summary)
            refresh()
        } catch {
            Self.log.error("Couldn't update the widget: \(String(describing: error))")
        }
    }
}
