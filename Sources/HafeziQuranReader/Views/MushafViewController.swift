import AppKit

final class MushafViewController: NSViewController {
    private let store = QuranReaderStore.shared

    private let scrollView = NSScrollView()
    private let canvasDocumentView = FlippedView()
    private let bookView = BookView()
    private let titleBar = ChromeView()
    let titleLabel = TitleLabel(labelWithString: "")

    private let welcomeLabel = NSTextField(wrappingLabelWithString: L.welcome)
    private let welcome = NSStackView()

    private let nextOverlayButton = NSButton()
    private let prevOverlayButton = NSButton()

    private let statusBar = ChromeView()
    private let spreadLabel = NSTextField(labelWithString: "")
    private let leftEndLabel = NSTextField(labelWithString: "")
    private let rightEndLabel = NSTextField(labelWithString: LocalNumber.format(1))
    private let pageSlider = NSSlider()
    private let surahStatusLabel = NSTextField(labelWithString: "")
    private let zoomResetButton = NSButton(title: "100%", target: nil, action: nil)

    private var currentRequest = ""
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
        setupWelcome()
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
        renderVisiblePages()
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

        bookView.delegate = self
        canvasDocumentView.addSubview(bookView)

        // The window title and toolbar sit on this instead of on the page canvas.
        titleBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(titleBar)

        titleLabel.font = UIFont.of(15, bold: true)
        titleLabel.lineBreakMode = .byTruncatingTail
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.setContentCompressionResistancePriority(.init(1), for: .horizontal)
        titleBar.addSubview(titleLabel)
        let besideSidebar = titleLabel.leadingAnchor.constraint(equalTo: titleBar.leadingAnchor, constant: 16)
        besideSidebar.priority = .init(700)
        NSLayoutConstraint.activate([
            besideSidebar,
            titleLabel.centerYAnchor.constraint(equalTo: titleBar.centerYAnchor)
        ])
    }

    private func setupOverlayTurnButtons() {
        configureEdgeButton(
            nextOverlayButton,
            symbol: "chevron.left",
            tooltip: L.nextPage + " (←)",
            action: #selector(goNext)
        )
        configureEdgeButton(
            prevOverlayButton,
            symbol: "chevron.right",
            tooltip: L.previousPage + " (→)",
            action: #selector(goPrev)
        )
        view.addSubview(nextOverlayButton)
        view.addSubview(prevOverlayButton)

        NSLayoutConstraint.activate([
            nextOverlayButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 12),
            nextOverlayButton.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),
            nextOverlayButton.widthAnchor.constraint(equalToConstant: 36),
            nextOverlayButton.heightAnchor.constraint(equalToConstant: 64),

            prevOverlayButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -12),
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
            .withSymbolConfiguration(.init(pointSize: 16, weight: .regular))
        button.wantsLayer = true
        button.layer?.cornerRadius = 10
        button.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.06).cgColor
        button.toolTip = tooltip
        button.target = self
        button.action = action
    }

    private func setupStatusBar() {
        statusBar.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(statusBar)

        // One hairline all round the canvas, so sidebar, title bar and status bar read as one frame.
        let top = Hairline(), bottom = Hairline(), side = Hairline()
        [top, bottom, side].forEach(view.addSubview)

        spreadLabel.font = UIFont.of(11)
        spreadLabel.textColor = .secondaryLabelColor
        spreadLabel.translatesAutoresizingMaskIntoConstraints = false

        leftEndLabel.font = UIFont.of(11)
        leftEndLabel.textColor = .secondaryLabelColor
        leftEndLabel.translatesAutoresizingMaskIntoConstraints = false

        rightEndLabel.font = UIFont.of(11)
        rightEndLabel.textColor = .secondaryLabelColor
        rightEndLabel.translatesAutoresizingMaskIntoConstraints = false

        pageSlider.translatesAutoresizingMaskIntoConstraints = false
        pageSlider.minValue = 1
        pageSlider.maxValue = Double(store.totalPages)
        pageSlider.isContinuous = true
        pageSlider.target = self
        pageSlider.action = #selector(sliderChanged(_:))

        surahStatusLabel.font = UIFont.of(11, bold: true)
        surahStatusLabel.textColor = .labelColor
        surahStatusLabel.alignment = .right
        surahStatusLabel.translatesAutoresizingMaskIntoConstraints = false

        zoomResetButton.translatesAutoresizingMaskIntoConstraints = false
        zoomResetButton.bezelStyle = .inline
        zoomResetButton.font = UIFont.of(11)
        zoomResetButton.target = self
        zoomResetButton.action = #selector(resetZoom)
        zoomResetButton.toolTip = L.actualSize + " (⌘0)"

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
        stack.spacing = 12
        statusBar.addSubview(stack)

        NSLayoutConstraint.activate([
            statusBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            statusBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            statusBar.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            statusBar.heightAnchor.constraint(equalToConstant: 36),

            top.topAnchor.constraint(equalTo: scrollView.topAnchor),
            top.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            top.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            top.heightAnchor.constraint(equalToConstant: 1),
            bottom.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            bottom.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            bottom.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            bottom.heightAnchor.constraint(equalToConstant: 1),
            side.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            side.topAnchor.constraint(equalTo: scrollView.topAnchor),
            side.bottomAnchor.constraint(equalTo: scrollView.bottomAnchor),
            side.widthAnchor.constraint(equalToConstant: 1),

            stack.leadingAnchor.constraint(equalTo: statusBar.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: statusBar.trailingAnchor, constant: -16),
            stack.centerYAnchor.constraint(equalTo: statusBar.centerYAnchor),

            spreadLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 120),
            surahStatusLabel.widthAnchor.constraint(greaterThanOrEqualToConstant: 110),

            titleBar.topAnchor.constraint(equalTo: view.topAnchor),
            titleBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            titleBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            titleBar.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),

            scrollView.topAnchor.constraint(equalTo: titleBar.bottomAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: statusBar.topAnchor)
        ])
    }

    /// Shown in place of the pages until the reader has chosen the PDF.
    private func setupWelcome() {
        welcomeLabel.font = UIFont.of(15)
        welcomeLabel.alignment = .center
        let choose = NSButton(title: L.choosePDF, target: self, action: #selector(choosePDF))
        choose.bezelStyle = .rounded
        choose.controlSize = .large
        choose.font = UIFont.of(13)
        choose.bezelColor = .controlAccentColor

        welcome.setViews([welcomeLabel, choose], in: .center)
        welcome.orientation = .vertical
        welcome.spacing = 20
        welcome.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(welcome)
        NSLayoutConstraint.activate([
            welcome.centerXAnchor.constraint(equalTo: scrollView.centerXAnchor),
            welcome.centerYAnchor.constraint(equalTo: scrollView.centerYAnchor),
            welcomeLabel.widthAnchor.constraint(equalToConstant: 440)
        ])
    }

    @objc private func choosePDF() { store.choosePDF() }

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

        let hasPDF = store.pdfDocument != nil
        welcome.isHidden = hasPDF
        welcomeLabel.textColor = btnTint // the canvas follows the reading theme, not the system's
        welcomeLabel.loosenLines()
        [scrollView, nextOverlayButton, prevOverlayButton].forEach { $0.isHidden = !hasPDF }

        // Update status bar
        leftEndLabel.stringValue = LocalNumber.format(store.totalPages)
        pageSlider.maxValue = Double(store.totalPages)
        pageSlider.doubleValue = Double(store.totalPages + 1 - store.currentPage)

        if store.twoPageMode {
            let sp = store.currentSpread
            if let l = sp.leftPage, let r = sp.rightPage {
                spreadLabel.stringValue = L.leftRight(l, r)
            } else {
                spreadLabel.stringValue = L.page(store.currentPage)
            }
        } else {
            spreadLabel.stringValue = L.page(store.currentPage, of: store.totalPages)
        }

        surahStatusLabel.stringValue = store.currentSurah?.title ?? L.appTitle
        let zoomPct = Int((store.zoomScale * 100).rounded())
        zoomResetButton.title = "\(zoomPct)%"
        zoomResetButton.isHidden = (zoomPct == 100)

        bookView.paperColor = store.theme.pageBackgroundColor
        bookView.spineShade = isDark ? 0.36 : 0.13
        layoutBookPages()
        renderVisiblePages(turn: store.turnDirection)
        let shown = visiblePages
        bookView.setHighlight(
            left: store.highlightedPage == shown.left,
            right: shown.right != nil && store.highlightedPage == shown.right
        )
    }

    /// Pages on show, as left/right page numbers. A lone page is `left`.
    private var visiblePages: (left: Int, right: Int?) { visiblePages(at: store.currentPage) }

    private func visiblePages(at page: Int) -> (left: Int, right: Int?) {
        guard store.twoPageMode else { return (page, nil) }
        let spread = QuranData.spread(containing: page, totalPages: store.totalPages)
        if let left = spread.leftPage, let right = spread.rightPage { return (left, right) }
        return (spread.rightPage ?? spread.leftPage ?? page, nil)
    }

    private func images(for shown: (left: Int, right: Int?), size: CGSize) -> BookView.Pages {
        BookView.Pages(
            leftNumber: shown.left, rightNumber: shown.right,
            left: store.cachedImage(shown.left, theme: store.theme, pixelSize: size),
            right: shown.right.flatMap { store.cachedImage($0, theme: store.theme, pixelSize: size) }
        )
    }

    private func layoutBookPages() {
        let clipSize = scrollView.contentView.bounds.size
        guard clipSize.width > 50, clipSize.height > 50 else { return }

        let padH: CGFloat = 56
        let padV: CGFloat = 18
        let availW = max(200, clipSize.width - padH * 2)
        let availH = max(200, clipSize.height - padV * 2)
        let columns: CGFloat = visiblePages.right == nil ? 1 : 2

        let pageH = min(availH, availW / columns / pageAspect) * store.zoomScale
        let bookSize = NSSize(width: pageH * pageAspect * columns, height: pageH)
        let docSize = NSSize(
            width: max(clipSize.width, bookSize.width + padH * 2),
            height: max(clipSize.height, bookSize.height + padV * 2)
        )
        canvasDocumentView.frame = NSRect(origin: .zero, size: docSize)
        bookView.frame = NSRect(
            x: (docSize.width - bookSize.width) / 2, y: (docSize.height - bookSize.height) / 2,
            width: bookSize.width, height: bookSize.height
        )
    }

    /// Exact pixels one page covers on this display.
    private var pagePixelSize: CGSize {
        let scale = view.window?.backingScaleFactor ?? 2
        let columns: CGFloat = visiblePages.right == nil ? 1 : 2
        return CGSize(width: (bookView.frame.width / columns * scale).rounded(), height: (bookView.frame.height * scale).rounded())
    }

    private func renderVisiblePages(turn: TurnDirection? = nil) {
        let size = pagePixelSize
        guard size.width > 0, size.height > 0 else { return }
        let theme = store.theme
        let (left, right) = visiblePages
        let document = store.pdfDocument.map { "\(ObjectIdentifier($0))" } ?? ""
        let request = "\(document)-\(left)-\(right ?? 0)-\(theme.rawValue)-\(size)"
        guard request != currentRequest else { return }
        currentRequest = request

        let present = { [weak self] in
            guard let self, self.currentRequest == request else { return }
            let pages = self.images(for: (left, right), size: size)
            if let turn {
                self.bookView.turn(to: pages, forward: turn == .forward)
            } else {
                self.bookView.show(pages)
            }
        }

        let visible = [left, right].compactMap { $0 }
        let step = visible.count
        let nearby = visible.map { $0 + step } + visible.map { $0 - step }
        let ready = visible.allSatisfy { store.cachedImage($0, theme: theme, pixelSize: size) != nil }
        if ready { present() }
        store.renderPages(ready ? [] : visible, thenPrepare: nearby, theme: theme, pixelSize: size) {
            if !ready { present() }
        }
    }
}

extension MushafViewController: BookViewDelegate {
    func bookView(_ view: BookView, pagesAfterTurning forward: Bool) -> BookView.Pages? {
        guard let target = store.turnTarget(forward: forward) else { return nil }
        let next = visiblePages(at: target)
        guard (next.right == nil) == (visiblePages.right == nil) else { return nil }
        return images(for: next, size: pagePixelSize)
    }

    func bookView(_ view: BookView, didTurn forward: Bool) {
        store.turnPage(forward: forward, animated: false)
    }
}

final class FlippedView: NSView {
    override var isFlipped: Bool { true }
}
