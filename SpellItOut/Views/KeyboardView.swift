// The on-screen keyboard. Keys take the colour (and symbol) of the best mark their letter
// has earned, so used letters show at a glance. Enter and Delete appear only if they're used.
import SwiftUI

struct KeyboardView: View {
    let marks: [Character: LetterMark]
    let onLetter: (Character) -> Void
    var onEnter: (() -> Void)?
    var onDelete: (() -> Void)?

    private let rows: [[Character]] = [
        Array("QWERTYUIOP"), Array("ASDFGHJKL"), Array("ZXCVBNM"),
    ]
    private let spacing: CGFloat = 5

    var body: some View {
        GeometryReader { proxy in
            let keyWidth = max(0, proxy.size.width - spacing * 9) / 10  // no width yet while opening
            VStack(spacing: 8) {
                ForEach(rows.indices, id: \.self) { index in
                    HStack(spacing: spacing) {
                        if index == 2, let onEnter {
                            wideKey("Enter", width: keyWidth * 1.5, action: onEnter) {
                                Text("ENTER").font(.system(size: 13, weight: .bold, design: .rounded))
                            }
                        }
                        ForEach(rows[index], id: \.self) { letter in
                            letterKey(letter, width: keyWidth)
                        }
                        if index == 2, let onDelete {
                            wideKey("Delete", width: keyWidth * 1.5, action: onDelete) {
                                Image(systemName: "delete.left").font(.title3.weight(.semibold))
                            }
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity)
        }
        .frame(height: 3 * 56 + 2 * 8)
    }

    private func letterKey(_ letter: Character, width: CGFloat) -> some View {
        let mark = marks[letter]
        return Button { onLetter(letter) } label: {
            ZStack(alignment: .topTrailing) {
                Text(String(letter))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if let mark, let symbol = Theme.symbol(for: mark) {
                    Image(systemName: symbol).font(.system(size: 6, weight: .black)).padding(3)
                }
            }
            .frame(width: width, height: 56)
            .foregroundStyle(mark == nil ? Color.primary : .white)
            .background(mark.map(Theme.colour) ?? Theme.keyBackground,
                        in: RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(mark.map { "\(letter), \(Theme.spokenName(for: $0))" } ?? String(letter))
    }

    private func wideKey(_ name: String, width: CGFloat, action: @escaping () -> Void,
                         @ViewBuilder label: () -> some View) -> some View {
        Button(action: action) {
            label()
                .frame(width: width, height: 56)
                .foregroundStyle(Color.primary)
                .background(Theme.keyBackground, in: RoundedRectangle(cornerRadius: 7))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
    }
}
