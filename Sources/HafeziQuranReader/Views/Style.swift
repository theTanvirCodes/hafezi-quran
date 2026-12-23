import AppKit

/// Interface fonts: BCC Purno for Bangla, IndoPak Nastaleeq for Arabic, the
/// Noto Nastaliq that comes with macOS for Urdu, the system font for English.
enum UIFont {
    static func of(_ size: CGFloat, bold: Bool = false) -> NSFont {
        let weight: NSFont.Weight = bold ? .semibold : .regular
        switch AppLanguage.current {
        case .bangla:
            // Purno is drawn small on its body, so it needs a larger size to look equal.
            return NSFont(name: bold ? "Purno-Bold" : "Purno-Regular", size: scaled(size, 1.16)) ?? .systemFont(ofSize: size, weight: weight)
        case .arabic:
            return arabic(size, bold: bold)
        case .urdu:
            // The cut of Noto Nastaliq that macOS keeps for interfaces. The ordinary one is twice as
            // tall as a line, and buttons cut off its dots.
            let font = CTFontCreateUIFontForLanguage(bold ? .emphasizedSystem : .system, scaled(size, 1.24), "ur" as CFString)
            return font.map { $0 as NSFont } ?? .systemFont(ofSize: size, weight: weight)
        case .english:
            break
        }
        return .systemFont(ofSize: size, weight: weight)
    }

    /// Also for the Arabic names shown beside the other languages.
    static func arabic(_ size: CGFloat, bold: Bool = false) -> NSFont {
        let weight: NSFont.Weight = bold ? .semibold : .regular
        guard let nastaleeq, let digits = NSFont(name: bold ? "NotoSansSyriac-Regular_SemiBold" : "NotoSansSyriac-Regular", size: size) else {
            return .systemFont(ofSize: size, weight: weight)
        }
        // The Quran font keeps its digits for verse numbers and draws them blank or in circles.
        // So the system font leads, a digits-only font comes next, and the letters come last.
        let size = scaled(size, 1.16)
        let system = NSFont.systemFont(ofSize: size, weight: weight)
        let descriptor = system.fontDescriptor.addingAttributes([.cascadeList: [digits.fontDescriptor, nastaleeq]])
        return NSFont(descriptor: descriptor, size: size) ?? system
    }

    /// Room to add between two lines of text: Nastaliq letters reach below their own line.
    static var extraLeading: CGFloat { AppLanguage.current == .urdu ? 4 : 0 }

    private static func scaled(_ size: CGFloat, _ factor: CGFloat) -> CGFloat { (size * factor * 2).rounded() / 2 }

    /// The bundled Arabic font, whatever its file is called.
    private static let nastaleeq: NSFontDescriptor? = {
        let fonts = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: "Fonts") ?? []
        guard let url = fonts.first(where: { !$0.lastPathComponent.hasPrefix("Purno") }) else { return nil }
        return (CTFontManagerCreateFontDescriptorsFromURL(url as CFURL) as? [NSFontDescriptor])?.first
    }()
}

/// The one surface shared by sidebar, title bar and status bar, so they read as a single frame.
final class ChromeView: NSView {
    override var wantsUpdateLayer: Bool { true }
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func updateLayer() { layer?.backgroundColor = NSColor.windowBackgroundColor.cgColor }
}

/// Hairline between the frame and the page canvas.
final class Hairline: NSView {
    override var wantsUpdateLayer: Bool { true }
    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        translatesAutoresizingMaskIntoConstraints = false
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
    override func updateLayer() { layer?.backgroundColor = NSColor.separatorColor.cgColor }
}

/// A number centred in a circle by the shape of its digits. A text label centres the font's
/// line box instead, which leaves Bangla digits too high.
final class NumberBadge: NSView {
    private let text: String
    private let isActive: Bool

    init(_ text: String, isActive: Bool) {
        self.text = text
        self.isActive = isActive
        super.init(frame: .zero)
        translatesAutoresizingMaskIntoConstraints = false
        setAccessibilityElement(true)
        setAccessibilityRole(.staticText)
        setAccessibilityLabel(text)
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func draw(_ dirtyRect: NSRect) {
        guard let context = NSGraphicsContext.current?.cgContext else { return }
        (isActive ? NSColor.controlAccentColor : NSColor.secondaryLabelColor.withAlphaComponent(0.15)).setFill()
        NSBezierPath(ovalIn: bounds).fill()

        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [
            .font: UIFont.of(11, bold: true),
            .foregroundColor: isActive ? NSColor.white : NSColor.secondaryLabelColor
        ]))
        let ink = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
        context.textPosition = CGPoint(x: bounds.midX - ink.midX, y: bounds.midY - ink.midY)
        CTLineDraw(line, context)
    }
}

/// The title in the title bar. In a narrow window it disappears rather than shrink to a letter and dots.
final class TitleLabel: NSTextField {
    override func setFrameSize(_ newSize: NSSize) {
        super.setFrameSize(newSize)
        alphaValue = newSize.width < 70 ? 0 : 1
    }
}

extension NSTextField {
    /// Spreads the lines of a longer text where the script needs it. Call after setting font and colour.
    func loosenLines() {
        guard UIFont.extraLeading > 0, let font, let textColor else { return }
        let style = NSMutableParagraphStyle()
        style.lineSpacing = UIFont.extraLeading
        style.alignment = alignment
        style.baseWritingDirection = .rightToLeft
        attributedStringValue = NSAttributedString(string: stringValue, attributes: [.font: font, .foregroundColor: textColor, .paragraphStyle: style])
    }
}

extension NSView {
    /// Mirrors a view tree for right-to-left languages.
    func applyLanguageDirection() {
        userInterfaceLayoutDirection = AppLanguage.current.isRightToLeft ? .rightToLeft : .leftToRight
        subviews.forEach { $0.applyLanguageDirection() }
    }
}
