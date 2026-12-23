import AppKit
import PDFKit

final class MushafViewController: NSViewController {
    private let store = QuranReaderStore.shared

    private let scrollView = NSScrollView()
    private let canvasDocumentView = FlippedView()
    private let bookContainer = NSView()
    private let leftPageImageView = NSImageView()
    private let rightPageImageView = NSImageView()
    private let spineShadowView = SpineShadowView()

    private let nextOverlayButton = NSButton()
    private let prevOverlayButton = NSButton()

    private let statusBar = NSVisualEffectView()
    private let spreadLabel = NSTextField(labelWithString: "")
    private let leftEndLabel = NSTextField(labelWithString: "")
    private let rightEndLabel = NSTextField(labelWithString: "১")
    private let pageSlider = NSSlider()
    private let surahStatusLabel = NSTextField(labelWithString: "")
    private let zoomResetButton = NSButton(title: "100%", target: nil, action: nil)

    private var currentRenderToken: Int = 0
    private let pageAspect: CGFloat = 361.44 / 526.08

    override func loadView() {
        let root = NSView(frame: NSRect(x: 0, y: 0, width: 960, height: 740))
        root.wantsLayer = true
        self.view = root
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupScrollAndPages()
        setupOverlayTurnButtons()
        setupStatusBar()
        setupGestures()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleStateChange),
            name: .quranStateDidChange,
            object: nil
        )

        refreshUI()
    }

    override func viewDidLayout() {
        super.viewDidLayout()
        layoutBookPages()
    }

    private func setupScrollAndPages() {
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = true
        scrollView.autohidesScrollers = true
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.documentView = canvasDocumentView
        view.addSubview(scrollView)

        bookContainer.wantsLayer = true
        bookContainer.layer?.cornerRadius = 6
        bookContainer.layer?.masksToBounds = false
        bookContainer.layer?.shadowColor = NSColor.black.cgColor
        bookContainer.layer?.shadowOpacity = 0.22
        bookContainer.layer?.shadowRadius = 14
        bookContainer.layer?.shadowOffset = CGSize(width: 0, height: -6)
        canvasDocumentView.addSubview(bookContainer)

        for iv in [leftPageImageView, rightPageImageView] {
            iv.imageScaling = .scaleProportionallyUpOrDown
            iv.wantsLayer = true
            iv.layer?.masksToBounds = true
            bookContainer.addSubview(iv)
        }

        spineShadowView.wantsLayer = true
        bookContainer.addSubview(spineShadowView)
    }

    private func setupOverlayTurnButtons() {
        configureEdgeButton(
            nextOverlayButton,
            symbol: "chevron.left",
            tooltip: "পরবর্তী পৃষ্ঠা (←)",
            action: #selector(goNext)
        )
        configureEdgeButton(
            prevOverlayButton,
            symbol: "chevron.right",
            tooltip: "পূর্ববর্তী পৃষ্ঠা (→)",
            action: #selector(goPrev)
        )
        view.addSubview(nextOverlayButton)
        view.addSubview(prevOverlayButton)

        NSLayoutConstraint.activate([
            nextOverlayButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            nextOverlayButton.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),
            nextOverlayButton.widthAnchor.constraint(equalToConstant: 36),
            nextOverlayButton.heightAnchor.constraint(equalToConstant: 64),

            prevOverlayButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            prevOverlayButton.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),
            prevOverlayButton.widthAnchor.constraint(equalToConstant: 36),
            prevOverlayButton.heightAnchor.constraint(equalToConstant: 64)
        ])
    }

    private func configureEdgeButton(_ button: NSButton, symbol: String, tooltip: String, action: Selector) {
        button.translatesAutoresizingMaskIntoConstraints = false
        button.bezelStyle = .regularSquare
        button.isBordered = false
        button.image = NSImage(systemSymbolName: symbol, accessibilityDescription: tooltip)?
            .withSymbolConfiguration(.init(pointSize: 16, weight: .semibold))
        button.wantsLayer = true
        button.layer?.cornerRadius = 10
        button.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.06).cgColor
        button.toolTip = tooltip
        button.target = self
        button.action = action
    }

    private func setupStatusBar() {
        statusBar.translatesAutoresizingMaskIntoConstraints = false
        statusBar.material = .headerView
        statusBar.blendingMode = .withinWindow
        statusBar.state = .active
        view.addSubview(statusBar)

        let topBorder = NSBox()
        topBorder.translatesAutoresizingMaskIntoConstraints = false
        topBorder.boxType = .separator
        statusBar.addSubview(topBorder)

        spreadLabel.font = .systemFont(ofSize: 11, weight: .medium)
        spreadLabel.textColor = .secondaryLabelColor
        spreadLabel.translatesAutoresizingMaskIntoConstraints = false

        leftEndLabel.font = .systemFont(ofSize: 10)
        leftEndLabel.textColor = .secondaryLabelColor
        leftEndLabel.translatesAutoresizingMaskIntoConstraints = false

        rightEndLabel.font = .systemFont(ofSize: 10)
        rightEndLabel.textColor = .secondaryLabelColor
        rightEndLabel.translatesAutoresizingMaskIntoConstraints = false

        pageSlider.translatesAutoresizingMaskIntoConstraints = false
        pageSlider.minValue = 1
        pageSlider.maxValue = Double(store.totalPages)
        pageSlider.isContinuous = true
        pageSlider.target = self
        pageSlider.action = #selector(sliderChanged(_:))

        surahStatusLabel.font = .systemFont(ofSize: 11, weight: .semibold)
        surahStatusLabel.textColor = .labelColor
        surahStatusLabel.alignment = .right
        surahStatusLabel.translatesAutoresizingMaskIntoConstraints = false

        zoomResetButton.translatesAutoresizingMaskIntoConstraints = false
        zoomResetButton.bezelStyle = .inline
        zoomResetButton.font = .systemFont(ofSize: 10, weight: .medium)
        zoomResetButton.target = self
        zoomResetButton.action = #selector(resetZoom)
        zoomResetButton.toolTip = "আসল সাইজে ফিরুন (⌘0)"

        let stack = NSStackView(views: [
            spreadLabel,
            leftEndLabel,
            pageSlider,
            rightEndLabel,
            surahStatusLabel,
            zoomResetButton
        ])
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 10
        statusBar.addSubview(stack)

        NSLayoutConstraint.activate([
            statusBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            statusBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            statusBar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            statusBar.heightAnchor.constraint(equalToConstant: 36),

            topBorder.leadingAnchor.constraint(equalTo: statusBar.leadingAnchor),
            topBorder.trailingAnchor.constraint(equalTo: statusBar.trailingAnchor),
            topBorder.topAnchor.constraint(equalTo: statusBar.topAnchor),

            stack.leadingAnchor.constraint(equalTo: statusBar.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: statusBar.trailingAnchor, constant: -16),
            stack.centerYAnchor.constraint(equalTo: statusBar.centerYAnchor),

            spreadLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 120),
            surahStatusLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 110),

            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: statusBar.topAnchor)
        ])
    }

    private func setupGestures() {
        let magnify = NSMagnificationGestureRecognizer(target: self, action: #selector(handleMagnify(_:)))
        scrollView.addGestureRecognizer(magnify)
    }

    @objc private func handleMagnify(_ gesture: NSMagnificationGestureRecognizer) {
        if gesture.state == .changed {
            let delta = gesture.magnification
            gesture.magnification = 0
            store.setZoom(store.zoomScale + delta)
        }
    }

    @objc private func goNext() { store.nextSpread() }
    @objc private func goPrev() { store.previousSpread() }
    @objc private func resetZoom() { store.resetZoom() }

    @objc private func sliderChanged(_ sender: NSSlider) {
        // RTL slider: Right = page 1, Left = last page
        let page = store.totalPages + 1 - Int(sender.doubleValue.rounded())
        store.goToPage(page, highlight: false)
    }

    @objc private func handleStateChange() {
        refreshUI()
    }

    private func refreshUI() {
        view.layer?.backgroundColor = store.theme.canvasColor.cgColor

        let isDark = store.theme == .night
        let btnBg = isDark ? NSColor.white.withAlphaComponent(0.10) : NSColor.black.withAlphaComponent(0.06)
        let btnTint = isDark ? NSColor.white.withAlphaComponent(0.85) : NSColor.black.withAlphaComponent(0.75)
        for btn in [nextOverlayButton, prevOverlayButton] {
            btn.layer?.backgroundColor = btnBg.cgColor
            btn.contentTintColor = btnTint
        }

        // Update status bar
        leftEndLabel.stringValue = BengaliNumber.format(store.totalPages)
        pageSlider.maxValue = Double(store.totalPages)
        pageSlider.doubleValue = Double(store.totalPages + 1 - store.currentPage)

        if store.twoPageMode {
            let sp = store.currentSpread
            if let l = sp.leftPage, let r = sp.rightPage {
                spreadLabel.stringValue = "বাম: \(BengaliNumber.format(l))  |  ডান: \(BengaliNumber.format(r))"
            } else {
                spreadLabel.stringValue = "পৃষ্ঠা \(BengaliNumber.format(store.currentPage))"
            }
        } else {
            spreadLabel.stringValue = "পৃষ্ঠা \(BengaliNumber.format(store.currentPage)) / \(BengaliNumber.format(store.totalPages))"
        }

        surahStatusLabel.stringValue = store.currentSurah?.nameBangla ?? "হাফেজী কুরআন"
        let zoomPct = Int((store.zoomScale * 100).rounded())
        zoomResetButton.title = "\(zoomPct)%"
        zoomResetButton.isHidden = (zoomPct == 100)

        // Render pages
        layoutBookPages()
        renderVisiblePages()
    }

    private func layoutBookPages() {
        let clipSize = scrollView.contentView.bounds.size
        guard clipSize.width > 50, clipSize.height > 50 else { return }

        let padH: CGFloat = 56
        let padV: CGFloat = 18
        let availW = max(200, clipSize.width - padH * 2)
        let availH = max(200, clipSize.height - padV * 2)

        let spread = store.currentSpread
        let showingTwo = store.twoPageMode && spread.leftPage != nil && spread.rightPage != nil

        let baseH: CGFloat
        if showingTwo {
            baseH = min(availH, (availW / 2.0) / pageAspect)
        } else {
            baseH = min(availH, availW / pageAspect)
        }

        let pageH = baseH * store.zoomScale
        let pageW = pageH * pageAspect
        let bookW = showingTwo ? (pageW * 2.0) : pageW
        let bookH = pageH

        let docW = max(clipSize.width, bookW + padH * 2)
        let docH = max(clipSize.height, bookH + padV * 2)
        canvasDocumentView.frame = NSRect(x: 0, y: 0, width: docW, height: docH)

        let bx = (docW - bookW) / 2.0
        let by = (docH - bookH) / 2.0
        bookContainer.frame = NSRect(x: bx, y: by, width: bookW, height: bookH)

        if showingTwo {
            leftPageImageView.isHidden = false
            rightPageImageView.isHidden = false
            spineShadowView.isHidden = false

            leftPageImageView.frame = NSRect(x: 0, y: 0, width: pageW, height: pageH)
            rightPageImageView.frame = NSRect(x: pageW, y: 0, width: pageW, height: pageH)
            spineShadowView.frame = NSRect(x: pageW - 18, y: 0, width: 36, height: pageH)
            spineShadowView.isDark = (store.theme == .night)
        } else {
            leftPageImageView.isHidden = false
            rightPageImageView.isHidden = true
            spineShadowView.isHidden = true
            leftPageImageView.frame = NSRect(x: 0, y: 0, width: pageW, height: pageH)
        }

        // Highlight border on jumped page
        applyPageBorder(leftPageImageView, pageNum: showingTwo ? spread.leftPage : (spread.rightPage ?? spread.leftPage ?? store.currentPage))
        applyPageBorder(rightPageImageView, pageNum: showingTwo ? spread.rightPage : nil)
    }

    private func applyPageBorder(_ imageView: NSImageView, pageNum: Int?) {
        if let pageNum, store.highlightedPage == pageNum {
            imageView.layer?.borderColor = NSColor.controlAccentColor.cgColor
            imageView.layer?.borderWidth = 3
        } else {
            imageView.layer?.borderColor = NSColor.clear.cgColor
            imageView.layer?.borderWidth = 0
        }
    }

    private func renderVisiblePages() {
        currentRenderToken += 1
        let token = currentRenderToken
        let theme = store.theme

        if store.twoPageMode {
            let sp = store.currentSpread
            if let l = sp.leftPage, let r = sp.rightPage {
                store.renderPage(l, theme: theme) { [weak self] img in
                    guard let self, self.currentRenderToken == token else { return }
                    self.leftPageImageView.image = img
                }
                store.renderPage(r, theme: theme) { [weak self] img in
                    guard let self, self.currentRenderToken == token else { return }
                    self.rightPageImageView.image = img
                }
            } else if let only = sp.rightPage ?? sp.leftPage {
                store.renderPage(only, theme: theme) { [weak self] img in
                    guard let self, self.currentRenderToken == token else { return }
                    self.leftPageImageView.image = img
                }
            }
        } else {
            store.renderPage(store.currentPage, theme: theme) { [weak self] img in
                guard let self, self.currentRenderToken == token else { return }
                self.leftPageImageView.image = img
            }
        }
    }
}

private final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}

private final class SpineShadowView: NSView {
    var isDark: Bool = false {
        didSet { needsDisplay = true }
    }

    override func draw(_ dirtyRect: NSRect) {
        let midX = bounds.midX
        let alpha: CGFloat = isDark ? 0.36 : 0.13
        let clear = NSColor.clear
        let shadow = NSColor.black.withAlphaComponent(alpha)

        if let leftGrad = NSGradient(starting: clear, ending: shadow) {
            leftGrad.draw(in: NSRect(x: 0, y: 0, width: midX, height: bounds.height), angle: 0)
        }
        if let rightGrad = NSGradient(starting: shadow, ending: clear) {
            rightGrad.draw(in: NSRect(x: midX, y: 0, width: bounds.width - midX, height: bounds.height), angle: 0)
        }
    }
}
