// The full-screen message shown when a game can't open or save: plain words, "Try again",
// and the technical detail behind "Details".
import SwiftUI

struct ProblemView: View {
    let message: String
    let detail: String
    let onRetry: () -> Void
    let onShowGames: () -> Void
    @State private var showingDetails = false

    var body: some View {
        ContentUnavailableView {
            Label(message, systemImage: "exclamationmark.triangle")
        } description: {
            if showingDetails { Text(detail).font(.footnote.monospaced()) }
        } actions: {
            Button("Try again", action: onRetry)
            Button(showingDetails ? "Hide details" : "Details") { showingDetails.toggle() }
            Button("Games", action: onShowGames)
        }
    }
}
