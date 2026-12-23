// Draws the picture behind the icons in the .dmg window, in normal and Retina size.
// Run from the project folder: swift Resources/dmg/draw_background.swift
// The result is kept in the repository, so this is needed only after changing the design.
import AppKit

let size = NSSize(width: 640, height: 400)
let paper = NSColor(red: 0.965, green: 0.945, blue: 0.895, alpha: 1)
let green = NSColor(red: 0.07, green: 0.36, blue: 0.24, alpha: 1)
let gold = NSColor(red: 0.72, green: 0.56, blue: 0.22, alpha: 1)
let ink = NSColor(red: 0.24, green: 0.25, blue: 0.22, alpha: 1)

for file in ["Purno Regular.ttf", "Purno Bold.ttf"] {
    let url = URL(fileURLWithPath: "Resources/Fonts/\(file)") as CFURL
    guard CTFontManagerRegisterFontsForURL(url, .process, nil) else { fatalError("Missing Resources/Fonts/\(file)") }
}
func purno(_ size: CGFloat, bold: Bool = false) -> NSFont {
    let family = (CTFontManagerCreateFontDescriptorsFromURL(URL(fileURLWithPath: "Resources/Fonts/Purno \(bold ? "Bold" : "Regular").ttf") as CFURL) as! [CTFontDescriptor])[0]
    return CTFontCreateWithFontDescriptor(family, size, nil) as NSFont
}

/// Draws one centred line with its top `top` points below the window's top edge.
func line(_ text: String, _ font: NSFont, _ color: NSColor, top: CGFloat) {
    let string = NSAttributedString(string: text, attributes: [.font: font, .foregroundColor: color])
    let box = string.size()
    string.draw(at: NSPoint(x: (size.width - box.width) / 2, y: size.height - top - box.height))
}

func draw() {
    paper.setFill(); NSRect(origin: .zero, size: size).fill()

    line("অ্যাপটা টেনে Applications ফোল্ডারে ছাড়ুন", purno(23, bold: true), green, top: 30)
    line("Drag the app onto the Applications folder", .systemFont(ofSize: 14), ink, top: 66)

    // The arrow sits between the two icons, level with their centres (see make_dmg.sh).
    let y = size.height - 190
    let arrow = NSBezierPath()
    arrow.move(to: NSPoint(x: 272, y: y)); arrow.line(to: NSPoint(x: 366, y: y))
    arrow.move(to: NSPoint(x: 350, y: y + 16)); arrow.line(to: NSPoint(x: 367, y: y)); arrow.line(to: NSPoint(x: 350, y: y - 16))
    arrow.lineWidth = 5; arrow.lineCapStyle = .round; arrow.lineJoinStyle = .round
    gold.setStroke(); arrow.stroke()

    gold.withAlphaComponent(0.45).setFill(); NSRect(x: 60, y: size.height - 306, width: 520, height: 1).fill()
    line("প্রথমবার Mac আটকালে: System Settings → Privacy & Security → Open Anyway", purno(14), ink, top: 319)
    line("If macOS blocks it the first time, click Open Anyway in Privacy & Security", .systemFont(ofSize: 12), ink, top: 345)
}

for scale in [1, 2] {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(size.width) * scale, pixelsHigh: Int(size.height) * scale,
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = size
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    draw()
    NSGraphicsContext.restoreGraphicsState()
    try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "Resources/dmg/background\(scale == 2 ? "@2x" : "").png"))
}
