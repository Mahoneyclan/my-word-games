// Draws the My Word Games: Spell It Out app icon (1024x1024 PNG): three letter tiles held like a hand of cards.
// Also draws the matching icon for its partner app, Deal Me In, so the two stay a pair.
// Run: swift tools/make_icon.swift words SpellItOut/Assets.xcassets/AppIcon.appiconset/AppIcon.png
//      swift tools/make_icon.swift cards deal-me-in-icon.png
import AppKit
import ImageIO
import UniformTypeIdentifiers

struct Design {
    let top: NSColor, bottom: NSColor
    let marks: [String]
    let tile: CGSize
    /// The point the fan turns around, below the icon, and how far up from it the tiles sit.
    let pivotY: CGFloat, tileY: CGFloat
}

func rgb(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> NSColor { NSColor(srgbRed: r, green: g, blue: b, alpha: 1) }
let ink = rgb(0.27, 0.13, 0.60)
let tileColours = [rgb(0.98, 0.45, 0.33), rgb(1, 0.80, 0.25), rgb(1, 0.98, 0.94)]  // coral, yellow, cream

let designs = [
    "words": Design(top: rgb(0.49, 0.30, 0.85), bottom: ink, marks: ["S", "I", "O"],
                    tile: CGSize(width: 320, height: 320), pivotY: -260, tileY: 640),
    "cards": Design(top: rgb(0.05, 0.62, 0.60), bottom: rgb(0.02, 0.36, 0.40), marks: ["♣", "♦", "♠"],
                    tile: CGSize(width: 300, height: 430), pivotY: -300, tileY: 620),
]

let arguments = CommandLine.arguments
guard arguments.count == 3, let design = designs[arguments[1]] else {
    print("Usage: swift tools/make_icon.swift words|cards <output.png>")
    exit(1)
}

let size = 1024
// No transparency: Apple rejects app icons that have it. iOS adds the rounded corners itself.
guard let space = CGColorSpace(name: CGColorSpace.sRGB),
      let ctx = CGContext(data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0,
                          space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { exit(1) }
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)

NSGradient(starting: design.top, ending: design.bottom)?
    .draw(in: CGRect(x: 0, y: 0, width: size, height: size), angle: -70)

let plainFont = NSFont.systemFont(ofSize: 220, weight: .heavy)
let font = plainFont.fontDescriptor.withDesign(.rounded).flatMap { NSFont(descriptor: $0, size: 220) } ?? plainFont

/// Each tile's tilt, and a sideways nudge that keeps its mark clear of the tile overlapping it.
let fan: [(degrees: CGFloat, nudge: CGFloat)] = [(18, -20), (0, -14), (-18, 0)]
for (index, place) in fan.enumerated() {
    ctx.saveGState()
    ctx.translateBy(x: 512, y: design.pivotY)
    ctx.rotate(by: place.degrees * .pi / 180)

    let tile = CGRect(origin: CGPoint(x: -design.tile.width / 2, y: design.tileY), size: design.tile)
    ctx.setShadow(offset: CGSize(width: 0, height: -14), blur: 34, color: CGColor(gray: 0, alpha: 0.28))
    tileColours[index].setFill()
    NSBezierPath(roundedRect: tile, xRadius: 72, yRadius: 72).fill()
    ctx.setShadow(offset: .zero, blur: 0, color: nil)

    let mark = NSAttributedString(string: design.marks[index], attributes: [.font: font, .foregroundColor: ink])
    let line = CTLineCreateWithAttributedString(mark)
    // Image bounds are measured from the current text position, so reset it first.
    ctx.textPosition = .zero
    let bounds = CTLineGetImageBounds(line, ctx)
    ctx.textPosition = CGPoint(x: tile.midX + place.nudge - bounds.midX, y: tile.midY - bounds.midY)
    CTLineDraw(line, ctx)
    ctx.restoreGState()
}

guard let image = ctx.makeImage(),
      let file = CGImageDestinationCreateWithURL(URL(fileURLWithPath: arguments[2]) as CFURL,
                                                 UTType.png.identifier as CFString, 1, nil) else { exit(1) }
CGImageDestinationAddImage(file, image, nil)
exit(CGImageDestinationFinalize(file) ? 0 : 1)
