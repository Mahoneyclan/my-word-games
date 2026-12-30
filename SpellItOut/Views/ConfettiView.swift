// A short burst of falling confetti, played each time `burst` goes up (on a win).
// Skipped when the person has Reduce Motion turned on.
import SwiftUI

struct ConfettiView: View {
    let burst: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var startDate: Date?

    private static let duration: TimeInterval = 2.5
    private static let pieces: [Piece] = (0..<80).map { _ in Piece() }

    var body: some View {
        TimelineView(.animation(paused: startDate == nil)) { timeline in
            Canvas { context, size in
                guard let startDate else { return }
                let elapsed = timeline.date.timeIntervalSince(startDate)
                guard elapsed < Self.duration else { return }
                for piece in Self.pieces {
                    let progress = elapsed / Self.duration
                    let x = size.width * (piece.x + 0.08 * sin(elapsed * piece.wobble))
                    let y = -20 + (size.height + 40) * progress * piece.speed
                    var tile = context
                    tile.translateBy(x: x, y: y)
                    tile.rotate(by: .degrees(elapsed * piece.spin))
                    tile.opacity = 1 - progress * progress
                    tile.fill(Path(CGRect(x: -4, y: -6, width: 8, height: 12)),
                              with: .color(Theme.confetti[piece.colour]))
                }
            }
        }
        .onChange(of: burst) {
            guard !reduceMotion else { return }
            startDate = .now
        }
        // Stops the animation once the burst is over; otherwise it keeps redrawing nothing.
        .task(id: startDate) {
            guard startDate != nil else { return }
            do { try await Task.sleep(for: .seconds(Self.duration)) } catch { return }  // a newer burst took over
            startDate = nil
        }
        .accessibilityHidden(true)
    }

    private struct Piece {
        let x = Double.random(in: 0...1)
        let speed = Double.random(in: 0.7...1.3)
        let wobble = Double.random(in: 2...6)
        let spin = Double.random(in: -360...360)
        let colour = Int.random(in: 0..<Theme.confetti.count)
    }
}
