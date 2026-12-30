// The parts every game's screen shares, so they look and work the same: the toolbar buttons,
// the message banner, the "New puzzle" button and its confirmation, and the simple stats sheet.
import SwiftUI

/// Games on the left; New, Stats and Settings on the right.
struct GameToolbar: ToolbarContent {
    let newTitle: String
    let onShowGames: () -> Void
    let onNew: () -> Void
    let onStats: () -> Void
    let onSettings: () -> Void

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("Games", systemImage: "square.grid.2x2.fill", action: onShowGames)
        }
        ToolbarItemGroup(placement: .topBarTrailing) {
            Button(newTitle, systemImage: "plus", action: onNew)
            Button("Stats", systemImage: "chart.bar.fill", action: onStats)
            Button("Settings", systemImage: "gearshape.fill", action: onSettings)
        }
    }
}

/// The game's name between the toolbar buttons, small enough to fit whole on a small iPhone.
/// Like the system's own bar titles, it doesn't grow with large text.
struct GameTitle: ToolbarContent {
    let name: String

    var body: some ToolbarContent {
        ToolbarItem(placement: .principal) {
            Text(name).font(.subheadline.bold()).lineLimit(1).minimumScaleFactor(0.7)
                .dynamicTypeSize(...DynamicTypeSize.large)
                .accessibilityAddTraits(.isHeader)
        }
    }
}

struct NewPuzzleButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text("New puzzle").font(.title3.bold()).frame(maxWidth: .infinity).frame(minHeight: 44)
        }
        .buttonStyle(.borderedProminent)
    }
}

extension View {
    /// A short message over the top of the view, read out by VoiceOver, that clears itself.
    func messageBanner(_ message: Binding<String?>) -> some View {
        modifier(MessageBanner(message: message))
    }

    func newPuzzleConfirmation(isPresented: Binding<Bool>, onConfirm: @escaping () -> Void) -> some View {
        confirmationDialog("Start a new puzzle?", isPresented: isPresented, titleVisibility: .visible) {
            Button("Start a new puzzle", role: .destructive, action: onConfirm)
            Button("Keep playing", role: .cancel) {}
        } message: {
            Text("You haven't finished this one, and you won't be able to come back to it.")
        }
    }
}

private struct MessageBanner: ViewModifier {
    @Binding var message: String?

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let message {
                    Text(message)
                        .font(.headline)
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .foregroundStyle(.white)
                        .background(Theme.accent, in: Capsule())
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .accessibilityAddTraits(.isStaticText)
                }
            }
            .animation(.default, value: message)
            .task(id: message) {
                guard let message else { return }
                AccessibilityNotification.Announcement(message).post()
                do { try await Task.sleep(for: .seconds(1.5)) } catch { return }  // a newer message took over
                self.message = nil
            }
    }
}

/// A stats sheet with a row of numbers, for the games without a chart.
struct NumbersStatsView: View {
    let title: String
    let numbers: [(value: Int, label: String)]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            HStack(alignment: .top) {
                ForEach(numbers, id: \.label) { StatNumber(value: $0.value, label: $0.label) }
            }
            .padding()
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .presentationDetents([.medium])
    }
}
