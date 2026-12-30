// The app's own colourful look: the colour, symbol and spoken name for each tile mark.
// Every mark has a symbol as well as a colour, so it never relies on colour alone.
import SwiftUI

enum Theme {
    // White letters sit on these, so keep them dark enough to read (4 to 1 or better).
    static let correct = Color(red: 0.03, green: 0.50, blue: 0.50)   // deep teal
    static let present = Color(red: 0.85, green: 0.30, blue: 0.18)   // deep coral
    static let absent = Color(red: 0.42, green: 0.46, blue: 0.53)    // soft slate
    static let accent = Color(red: 0.49, green: 0.30, blue: 0.85)    // violet, for buttons
    static let ladder = Color(red: 0.13, green: 0.36, blue: 0.70)     // deep blue, for Change a Word's card
    static let keyBackground = Color(.systemGray5)

    static func colour(for mark: LetterMark) -> Color {
        switch mark {
        case .correct: correct
        case .present: present
        case .absent: absent
        }
    }

    /// Small corner symbol: a tick for right place, a dot for wrong place, none for absent.
    static func symbol(for mark: LetterMark) -> String? {
        switch mark {
        case .correct: "checkmark"
        case .present: "circle.fill"
        case .absent: nil
        }
    }

    static func spokenName(for mark: LetterMark) -> String {
        switch mark {
        case .correct: "right place"
        case .present: "in the word, wrong place"
        case .absent: "not in the word"
        }
    }

    /// Bands behind found words in Find a Word; the letters stay readable on top.
    static let bands: [Color] = [correct, present, .yellow, .pink, .blue, .green]

    /// Bright colours for the win confetti.
    static let confetti: [Color] = [correct, present, accent, .yellow, .pink, .blue]
}
