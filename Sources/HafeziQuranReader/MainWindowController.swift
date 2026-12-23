import AppKit

private extension NSToolbarItem.Identifier {
    static let toggleSidebar = NSToolbarItem.Identifier("toggleSidebar")
    static let pageNavigation = NSToolbarItem.Identifier("pageNavigation")
    static let bookmark = NSToolbarItem.Identifier("bookmark")
    static let layoutToggle = NSToolbarItem.Identifier("layoutToggle")
    static let themeMenu = NSToolbarItem.Identifier("themeMenu")
    static let zoomControls = NSToolbarItem.Identifier("zoomControls")
    static let languageMenu = NSToolbarItem.Identifier("languageMenu")
}

/// The list of languages, shared by the menu bar and the toolbar.
enum LanguageMenu {
    private final class Target: NSObject {
        @objc func choose(_ sender: NSMenuItem) {
            guard let raw = sender.representedObject as? String, let language = AppLanguage(rawValue: raw) else { return }
            // Rebuilding the interface has to wait until the menu that was clicked has closed.
            DispatchQueue.main.async { AppLanguage.current = language }
        }
    }
    private static let target = Target()

    static func items() -> [NSMenuItem] {
        AppLanguage.allCases.map { language in
            let item = NSMenuItem(title: language.nativeName, action: #selector(Target.choose(_:)), keyEquivalent: "")
            item.target = target
            item.representedObject = language.rawValue
            item.state = language == .current ? .on : .off
            return item
        }
    }
}

final class MainWindow: NSWindow {
    override func keyDown(with event: NSEvent) {
        // Don't intercept arrow keys when user is typing in a text field
        if let responder = firstResponder as? NSTextView, responder.isEditable {
            super.keyDown(with: event)
            return
        }

        switch event.keyCode {
        case 123: // Left arrow -> RTL Next Spread
            QuranReaderStore.shared.nextSpread(animated: !event.isARepeat)
        case 124: // Right arrow -> RTL Previous Spread
            QuranReaderStore.shared.previousSpread(animated: !event.isARepeat)
        case 49:  // Space -> Next Spread
            QuranReaderStore.shared.nextSpread(animated: !event.isARepeat)
        default:
            super.keyDown(with: event)
        }
    }
}

final class MainWindowController: NSWindowController, NSToolbarDelegate {
    private let store = QuranReaderStore.shared
    private var splitVC = NSSplitViewController()
    private(set) var sidebarVC = SidebarViewController()
    private var sidebarItem: NSSplitViewItem?

    private var mushafVC = MushafViewController()
    private let navigationStack = NSStackView()
    private var titleEnd: NSLayoutConstraint?
    private let pageBadgeButton = NSButton(title: "", target: nil, action: nil)
    private var themeMenu: NSMenu?
    private var bookmarkButton: NSButton?
    private var layoutButton: NSButton?
    private var jumpButton: NSButton?
    private var jumpPopover = NSPopover()

    init() {
        let window = MainWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1280, height: 840),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.minSize = NSSize(width: 960, height: 640)
        window.title = L.appTitle
        window.titleVisibility = .hidden // the title bar shows it, in the interface font
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        window.toolbarStyle = .unified
        window.center()

        super.init(window: window)

        buildInterface()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateToolbarState),
            name: .quranStateDidChange,
            object: nil
        )
    }

    /// Creates everything that carries text. Runs again when the language changes.
    private func buildInterface() {
        guard let window else { return }
        let split = NSSplitViewController()
        let sidebar = SidebarViewController()
        let mushaf = MushafViewController()

        // A plain item, not `sidebarWithViewController`: the system would float that one as a
        // rounded translucent card, which clashes with the flat title and status bars.
        let item = NSSplitViewItem(viewController: sidebar)
        item.minimumThickness = 280
        item.maximumThickness = 380
        item.canCollapse = true
        item.holdingPriority = .init(260)
        split.addSplitViewItem(item)

        let contentItem = NSSplitViewItem(viewController: mushaf)
        contentItem.minimumThickness = 600
        split.addSplitViewItem(contentItem)
        split.splitView.dividerStyle = .thin

        splitVC = split
        sidebarVC = sidebar
        mushafVC = mushaf
        sidebarItem = item

        let frame = window.frame
        window.contentViewController = split
        window.setFrame(frame, display: true)

        // The title follows the sidebar's edge but stops beside the sidebar button, and ends before
        // the centred controls. Those are pinned to the window, so toggling the sidebar never moves them.
        let titleEnd = mushaf.titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: split.view.centerXAnchor)
        NSLayoutConstraint.activate([
            mushaf.titleLabel.leadingAnchor.constraint(greaterThanOrEqualTo: split.view.leadingAnchor, constant: 150),
            titleEnd
        ])
        self.titleEnd = titleEnd

        let popoverVC = ParaPagePopoverController()
        popoverVC.onDismiss = { [weak self] in self?.jumpPopover.performClose(nil) }
        jumpPopover = NSPopover()
        jumpPopover.behavior = .transient
        jumpPopover.contentViewController = popoverVC

        let toolbar = NSToolbar(identifier: "HafeziQuranToolbar")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = false
        toolbar.centeredItemIdentifiers = [.pageNavigation]
        window.toolbar = toolbar
        updateToolbarState()
    }

    func rebuildInterface() {
        let tab = sidebarVC.selectedTab
        let collapsed = sidebarItem?.isCollapsed ?? false
        let width = sidebarVC.view.frame.width
        jumpPopover.close()
        buildInterface()
        sidebarVC.selectTab(tab)
        if collapsed {
            sidebarItem?.isCollapsed = true
        } else {
            splitVC.splitView.setPosition(width, ofDividerAt: 0)
        }
        window?.makeFirstResponder(nil)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - NSToolbarDelegate
    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [
            .toggleSidebar,
            .flexibleSpace,
            .pageNavigation,
            .flexibleSpace,
            .bookmark,
            .layoutToggle,
            .themeMenu,
            .languageMenu,
            .zoomControls
        ]
    }

    func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        toolbarDefaultItemIdentifiers(toolbar)
    }

    func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier itemIdentifier: NSToolbarItem.Identifier, willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        switch itemIdentifier {
        case .toggleSidebar:
            let item = NSToolbarItem(itemIdentifier: itemIdentifier)
            item.label = L.toggleSidebar
            item.toolTip = L.toggleSidebar + " (⌘S)"
            item.image = NSImage(systemSymbolName: "sidebar.left", accessibilityDescription: L.toggleSidebar)
            item.target = self
            item.action = #selector(toggleSidebar)
            return item

        case .pageNavigation:
            let item = NSToolbarItem(itemIdentifier: itemIdentifier)
            item.label = L.page

            let nextBtn = NSButton(image: NSImage(systemSymbolName: "chevron.left", accessibilityDescription: L.nextPage)!, target: self, action: #selector(nextSpread))
            nextBtn.bezelStyle = .texturedRounded
            nextBtn.toolTip = L.nextPage + " (←)"

            pageBadgeButton.bezelStyle = .texturedRounded
            pageBadgeButton.font = UIFont.of(12)
            pageBadgeButton.target = self
            pageBadgeButton.action = #selector(showParaPageJumpPopover)
            pageBadgeButton.toolTip = L.findByParaPage + " (⌘G)"

            let prevBtn = NSButton(image: NSImage(systemSymbolName: "chevron.right", accessibilityDescription: L.previousPage)!, target: self, action: #selector(prevSpread))
            prevBtn.bezelStyle = .texturedRounded
            prevBtn.toolTip = L.previousPage + " (→)"

            // In a stack, because a button placed directly in the toolbar gets the system font forced on it.
            let jump = NSButton(title: L.tabParaPage, image: NSImage(systemSymbolName: "magnifyingglass", accessibilityDescription: nil)!, target: self, action: #selector(showParaPageJumpPopover))
            jump.bezelStyle = .texturedRounded
            jump.imagePosition = .imageLeading
            jump.font = UIFont.of(12)
            jump.toolTip = L.findByParaPage + " (⌘G)"
            jumpButton = jump

            navigationStack.setViews([jump, nextBtn, pageBadgeButton, prevBtn], in: .leading)
            navigationStack.orientation = .horizontal
            navigationStack.spacing = 4
            navigationStack.setCustomSpacing(12, after: jump)
            item.view = navigationStack
            return item

        case .bookmark:
            let item = NSToolbarItem(itemIdentifier: itemIdentifier)
            item.label = L.bookmark
            item.toolTip = L.toggleBookmark + " (⌘B)"
            let btn = NSButton(image: NSImage(systemSymbolName: "bookmark", accessibilityDescription: L.bookmark)!, target: self, action: #selector(toggleBookmark))
            btn.bezelStyle = .texturedRounded
            self.bookmarkButton = btn
            item.view = btn
            return item

        case .layoutToggle:
            let item = NSToolbarItem(itemIdentifier: itemIdentifier)
            item.label = L.toggleTwoPages
            item.toolTip = L.toggleTwoPages + " (⌘D)"
            let btn = NSButton(image: NSImage(systemSymbolName: "book", accessibilityDescription: L.toggleTwoPages)!, target: self, action: #selector(toggleTwoPageMode))
            btn.bezelStyle = .texturedRounded
            self.layoutButton = btn
            item.view = btn
            return item

        case .themeMenu:
            let item = NSMenuToolbarItem(itemIdentifier: itemIdentifier)
            item.label = L.theme
            item.toolTip = L.theme
            item.image = NSImage(systemSymbolName: "circle.lefthalf.filled", accessibilityDescription: L.theme)
            let menu = NSMenu()
            menu.font = UIFont.of(13)
            for (idx, theme) in ReadingTheme.allCases.enumerated() {
                let mi = NSMenuItem(title: theme.label, action: #selector(selectTheme(_:)), keyEquivalent: "")
                mi.target = self
                mi.tag = idx
                mi.state = theme == store.theme ? .on : .off
                mi.image = NSImage(systemSymbolName: theme.symbolName, accessibilityDescription: nil)
                menu.addItem(mi)
            }
            item.menu = menu
            themeMenu = menu
            return item

        case .languageMenu:
            let item = NSMenuToolbarItem(itemIdentifier: itemIdentifier)
            item.label = L.language
            item.toolTip = L.language
            item.image = NSImage(systemSymbolName: "globe", accessibilityDescription: L.language)
            let menu = NSMenu()
            for item in LanguageMenu.items() { menu.addItem(item) }
            item.menu = menu
            return item

        case .zoomControls:
            let item = NSToolbarItem(itemIdentifier: itemIdentifier)
            item.label = L.zoomIn
            let seg = NSSegmentedControl(
                images: [
                    NSImage(systemSymbolName: "minus.magnifyingglass", accessibilityDescription: L.zoomOut)!,
                    NSImage(systemSymbolName: "plus.magnifyingglass", accessibilityDescription: L.zoomIn)!
                ],
                trackingMode: .momentary,
                target: self,
                action: #selector(zoomSegmentClicked(_:))
            )
            seg.segmentStyle = .texturedRounded
            item.view = seg
            return item

        default:
            return nil
        }
    }

    // MARK: - Actions
    @objc func showParaPageJumpPopover() {
        if jumpPopover.isShown {
            jumpPopover.performClose(nil)
        } else if let anchor = jumpButton ?? pageBadgeButton as NSView? {
            jumpPopover.show(relativeTo: anchor.bounds, of: anchor, preferredEdge: .maxY)
        }
    }

    @objc func toggleSidebar() {
        guard let sidebarItem else { return }
        sidebarItem.animator().isCollapsed = !sidebarItem.isCollapsed
    }

    @objc func nextSpread() { store.nextSpread() }
    @objc func prevSpread() { store.previousSpread() }
    @objc func toggleBookmark() { store.toggleBookmark() }
    @objc func toggleTwoPageMode() { store.toggleTwoPageMode() }
    @objc func zoomIn() { store.zoomIn() }
    @objc func zoomOut() { store.zoomOut() }
    @objc func resetZoom() { store.resetZoom() }

    @objc private func zoomSegmentClicked(_ sender: NSSegmentedControl) {
        if sender.selectedSegment == 0 {
            store.zoomOut()
        } else {
            store.zoomIn()
        }
    }

    @objc private func selectTheme(_ sender: NSMenuItem) {
        let all = ReadingTheme.allCases
        guard sender.tag >= 0 && sender.tag < all.count else { return }
        store.setTheme(all[sender.tag])
    }

    @objc private func updateToolbarState() {
        if let info = store.currentParaInfo {
            pageBadgeButton.title = "\(L.para(info.para.id)) • \(L.page(info.pageInPara, of: info.para.pageCount))"
        } else if store.currentPage == 1 {
            pageBadgeButton.title = L.cover
        } else if store.currentPage == 612 {
            pageBadgeButton.title = L.dua
        } else {
            pageBadgeButton.title = L.index(store.currentPage)
        }

        var title = L.appTitle
        if let surah = store.currentSurah, let info = store.currentParaInfo {
            // "Surah" is left out in English, where the longest names would not fit.
            let name = AppLanguage.current == .english ? surah.nameEnglish : surah.title
            title = "\(name) • \(L.para(info.para.id))"
        }
        window?.title = title
        mushafVC.titleLabel.stringValue = title
        titleEnd?.constant = -navigationStack.fittingSize.width / 2 - 12

        for item in themeMenu?.items ?? [] where item.action == #selector(selectTheme(_:)) {
            item.state = ReadingTheme.allCases[item.tag] == store.theme ? .on : .off
        }

        let bmIcon = store.isCurrentPageBookmarked ? "bookmark.fill" : "bookmark"
        bookmarkButton?.image = NSImage(systemSymbolName: bmIcon, accessibilityDescription: L.bookmark)
        bookmarkButton?.contentTintColor = store.isCurrentPageBookmarked ? .controlAccentColor : nil

        let layoutIcon = store.twoPageMode ? "book" : "doc"
        layoutButton?.image = NSImage(systemSymbolName: layoutIcon, accessibilityDescription: L.toggleTwoPages)
    }
}
