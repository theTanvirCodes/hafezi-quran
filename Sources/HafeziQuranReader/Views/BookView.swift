import AppKit
import QuartzCore

protocol BookViewDelegate: AnyObject {
    /// The pages one leaf further on, or nil if there are none or they need another layout.
    func bookView(_ view: BookView, pagesAfterTurning forward: Bool) -> BookView.Pages?
    /// The reader turned the leaf by hand.
    func bookView(_ view: BookView, didTurn forward: Bool)
}

/// The open book: one or two pages, the spine shade, and the turning leaf.
final class BookView: NSView {
    /// What is on show. Images are nil until they have been rendered.
    struct Pages {
        var leftNumber: Int
        var rightNumber: Int?
        var left: CGImage?   // also the only page when a single page is shown
        var right: CGImage?

        var isSpread: Bool { rightNumber != nil }

        func isSamePlace(as other: Pages) -> Bool {
            leftNumber == other.leftNumber && rightNumber == other.rightNumber
        }
    }

    /// A leaf on its way from `old` to `new`.
    private struct Turn {
        let old: Pages
        var new: Pages
        let forward: Bool
        /// 0 on the left, 1 on the right, whichever way it is being turned.
        var progress: Double
        var twist: Double
        var phase: Phase

        enum Phase {
            case held(target: Double)
            case moving(from: Double, to: Double, start: CFTimeInterval, duration: CFTimeInterval, byHand: Bool)
        }

        var landsOnNew: Bool {
            if case let .moving(_, to, _, _, _) = phase { return to == (forward ? 1 : 0) }
            return false
        }
    }

    static let turnDuration: CFTimeInterval = 0.8

    weak var delegate: BookViewDelegate?

    private let stage = CALayer()
    private let leftPage = CALayer()
    private let rightPage = CALayer()
    private let spine = CAGradientLayer()
    private let curlLayer = CAMetalLayer()
    private let curl = PageCurlRenderer()

    private var pages = Pages(leftNumber: 0, rightNumber: 1, left: nil, right: nil)
    private var turn: Turn?
    private var frameClock: CADisplayLink?

    var paperColor: NSColor = .white {
        didSet { withoutAnimation { [leftPage, rightPage].forEach { $0.backgroundColor = paperColor.cgColor } } }
    }

    var spineShade: CGFloat = 0.13 {
        didSet {
            let clear = NSColor.clear.cgColor
            withoutAnimation { spine.colors = [clear, NSColor.black.withAlphaComponent(spineShade).cgColor, clear] }
        }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = false
        layer?.addSublayer(stage)
        stage.shadowColor = NSColor.black.cgColor
        stage.shadowOpacity = 0.22
        stage.shadowRadius = 14
        stage.shadowOffset = CGSize(width: 0, height: -6)
        for page in [leftPage, rightPage] {
            page.contentsGravity = .resize
            stage.addSublayer(page)
        }
        spine.startPoint = CGPoint(x: 0, y: 0.5)
        spine.endPoint = CGPoint(x: 1, y: 0.5)
        stage.addSublayer(spine)

        curlLayer.device = curl?.device
        curlLayer.pixelFormat = .bgra8Unorm
        curlLayer.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        curlLayer.isOpaque = false
        curlLayer.presentsWithTransaction = true // keeps the leaf in step with the pages below it
        curlLayer.isHidden = true
        layer?.addSublayer(curlLayer)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func setFrameSize(_ newSize: NSSize) {
        if newSize != frame.size { finishTurn() }
        super.setFrameSize(newSize)
    }

    override func layout() {
        super.layout()
        layoutPages()
    }

    private var pageSize: CGSize {
        CGSize(width: pages.isSpread ? bounds.width / 2 : bounds.width, height: bounds.height)
    }

    /// Where the leaf is attached: the middle of a spread, the right side of a lone page.
    private var hingeX: CGFloat { pageSize.width }

    private func layoutPages() {
        withoutAnimation {
            let size = pageSize
            stage.frame = bounds
            stage.shadowPath = CGPath(rect: stage.bounds, transform: nil)
            leftPage.frame = CGRect(origin: .zero, size: size)
            rightPage.frame = CGRect(x: size.width, y: 0, width: size.width, height: size.height)
            rightPage.isHidden = !pages.isSpread
            spine.isHidden = !pages.isSpread
            spine.frame = CGRect(x: size.width - 18, y: 0, width: 36, height: size.height)
        }
    }

    // MARK: - Showing pages

    func show(_ new: Pages) {
        if var running = turn, running.landsOnNew, running.new.isSamePlace(as: new) {
            // Already on the way there; only the images may be newer.
            running.new = new
            turn = running
            pages = new
            layPagesUnderLeaf()
            return
        }
        finishTurn()
        pages = new
        layoutPages()
        showPagesFlat()
    }

    func setHighlight(left: Bool, right: Bool) {
        withoutAnimation {
            for (page, on) in [(leftPage, left), (rightPage, right)] {
                page.borderColor = NSColor.controlAccentColor.cgColor
                page.borderWidth = on ? 3 : 0
            }
        }
    }

    /// Turns one leaf like a printed mushaf: going forward, the left page lifts and falls to the right.
    func turn(to new: Pages, forward: Bool) {
        finishTurn()
        guard canAnimate, new.isSpread == pages.isSpread else {
            show(new)
            return
        }
        start(Turn(
            old: pages, new: new, forward: forward, progress: forward ? 0 : 1, twist: -0.10,
            phase: .moving(from: forward ? 0 : 1, to: forward ? 1 : 0, start: CACurrentMediaTime(), duration: Self.turnDuration, byHand: false)
        ))
        pages = new
    }

    private var canAnimate: Bool {
        curl != nil && bounds.width > 0 && window != nil && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }

    private func showPagesFlat() {
        withoutAnimation {
            leftPage.contents = pages.left
            rightPage.contents = pages.right
        }
    }

    // MARK: - Turning by hand

    private var pressPoint: CGPoint?
    /// The held point: its distance from the spine, where it started, and how far it moves per point of drag.
    private var grab: (s: Double, startX: Double, reach: Double) = (1, 0, 1)
    private var lastDrag: (x: CGFloat, time: TimeInterval) = (0, 0)
    private var dragSpeed: CGFloat = 0

    override func mouseDown(with event: NSEvent) {
        window?.makeFirstResponder(nil) // so the arrow keys work again after a search
        finishTurn()
        let point = convert(event.locationInWindow, from: nil)
        pressPoint = point
        lastDrag = (point.x, event.timestamp)
        dragSpeed = 0
    }

    override func mouseDragged(with event: NSEvent) {
        guard let press = pressPoint else { return }
        let point = convert(event.locationInWindow, from: nil)
        let elapsed = event.timestamp - lastDrag.time
        if elapsed > 0 { dragSpeed = dragSpeed * 0.4 + (point.x - lastDrag.x) / elapsed * 0.6 }
        lastDrag = (point.x, event.timestamp)

        if turn == nil {
            guard abs(point.x - press.x) > 4 else { return }
            // On a spread the page under the pointer turns; a lone page goes by the direction of the pull.
            let forward = pages.isSpread ? press.x < hingeX : point.x > press.x
            guard canAnimate, (point.x > press.x) == forward,
                  let new = delegate?.bookView(self, pagesAfterTurning: forward) else { return }
            let distance = Double(abs(press.x - hingeX) / pageSize.width)
            let s = pages.isSpread || forward ? max(0.4, min(1, distance)) : 1
            let startX = (forward ? -s : s) * pageSize.width
            // Going back on a lone page, the leaf comes in from outside the page, so it has twice as far to go.
            grab = (s, startX, pages.isSpread || forward ? 1 : 2)
            NSCursor.closedHand.push()
            start(Turn(
                old: pages, new: new, forward: forward, progress: forward ? 0 : 1,
                twist: Double(press.y / bounds.height - 0.5) * 0.36, phase: .held(target: forward ? 0 : 1)
            ))
        }
        guard var held = turn, case .held = held.phase else { return }
        held.phase = .held(target: LeafShape.progress(
            pointAt: grab.s, toReach: grab.startX + (point.x - press.x) * grab.reach, pageSize: pageSize, direction: held.forward ? 1 : -1
        ))
        turn = held
    }

    override func mouseUp(with event: NSEvent) {
        pressPoint = nil
        guard var held = turn, case let .held(target) = held.phase else { return }
        NSCursor.pop()
        if event.timestamp - lastDrag.time > 0.12 { dragSpeed = 0 } // it was held still before letting go

        let done = held.forward ? target : 1 - target
        let speed = held.forward ? dragSpeed : -dragSpeed
        let completes = speed > 350 || (speed > -350 && done > 0.35)
        let end: Double = completes == held.forward ? 1 : 0
        held.phase = .moving(
            from: held.progress, to: end, start: CACurrentMediaTime(),
            duration: 0.22 + 0.45 * abs(end - held.progress), byHand: true
        )
        turn = held
        if completes {
            pages = held.new
            delegate?.bookView(self, didTurn: held.forward)
        }
    }

    // MARK: - Running a turn

    private func start(_ new: Turn) {
        turn = new
        layPagesUnderLeaf()
        frameClock?.invalidate()
        let clock = displayLink(target: self, selector: #selector(nextFrame))
        clock.add(to: .main, forMode: .common)
        frameClock = clock
    }

    /// Puts the right images on the leaf, and on the pages it uncovers and lands on.
    private func layPagesUnderLeaf() {
        guard let turn else { return }
        let left = turn.forward ? turn.new : turn.old   // seen when the leaf is on the right
        let right = turn.forward ? turn.old : turn.new  // seen when the leaf is on the left
        let front = turn.forward ? turn.old.left : turn.new.left
        let back = turn.forward ? turn.new.right : turn.old.right
        curl?.setFaces(front: front, back: turn.new.isSpread ? back : nil, paper: paperColor.cgColor)
        withoutAnimation {
            leftPage.contents = left.left
            rightPage.contents = right.right
            drawLeaf()
        }
    }

    @objc private func nextFrame() {
        guard var current = turn else { return }
        switch current.phase {
        case let .held(target):
            guard abs(target - current.progress) > 0.0005 else { return }
            current.progress += (target - current.progress) * 0.45
        case let .moving(from, to, start, duration, byHand):
            let time = min(1, (CACurrentMediaTime() - start) / duration)
            // Let go by hand, it is already moving, so it only slows down.
            let eased = byHand ? 1 - pow(1 - time, 2.4) : time * time * (3 - 2 * time)
            current.progress = from + (to - from) * eased
            if time >= 1 {
                finishTurn()
                return
            }
        }
        turn = current
        withoutAnimation { drawLeaf() }
    }

    /// Ends a turn at once, leaving `pages` lying flat.
    private func finishTurn() {
        guard let ended = turn else { return }
        if case .held = ended.phase {
            NSCursor.pop()
            pressPoint = nil
        }
        turn = nil
        frameClock?.invalidate()
        frameClock = nil
        withoutAnimation {
            curlLayer.isHidden = true
            showPagesFlat()
        }
        curl?.releaseFaces()
    }

    private func drawLeaf() {
        guard let turn, let curl, let canvas = superview else { return }
        let size = pageSize
        // Room for the leaf to rise out of the book, but never more than is visible.
        let raised = bounds.insetBy(dx: -size.width * 0.25, dy: -size.height * 0.16)
        let area = raised.intersection(convert(canvas.visibleRect, from: canvas)).integral
        guard !area.isEmpty else { return }

        let scale = window?.backingScaleFactor ?? 2
        curlLayer.frame = area
        curlLayer.contentsScale = scale
        curlLayer.drawableSize = CGSize(width: area.width * scale, height: area.height * scale)
        guard let drawable = curlLayer.nextDrawable() else { return }

        let opacity: Double
        if turn.new.isSpread {
            opacity = 1
        } else {
            // A lone page has nowhere to land, so it fades once it has left.
            let gone = max(0, min(1, (turn.progress - 0.45) / 0.4))
            opacity = 1 - gone * gone * (3 - 2 * gone)
        }
        let scene = PageCurlRenderer.Scene(
            leaf: LeafShape(pageSize: size, progress: turn.progress, direction: turn.forward ? 1 : -1, twist: turn.twist),
            viewport: area.offsetBy(dx: -hingeX, dy: 0),
            book: bounds.offsetBy(dx: -hingeX, dy: 0),
            spineShade: turn.new.isSpread ? spineShade : 0,
            opacity: opacity
        )
        guard let commands = curl.draw(scene, into: drawable.texture) else { return }
        curlLayer.isHidden = false
        commands.commit()
        commands.waitUntilScheduled()
        drawable.present()
    }

    private func withoutAnimation(_ body: () -> Void) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        body()
        CATransaction.commit()
    }
}
