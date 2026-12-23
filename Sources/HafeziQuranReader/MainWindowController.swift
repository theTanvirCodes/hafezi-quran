import AppKit

private extension NSToolbarItem.Identifier {
    static let toggleSidebar = NSToolbarItem.Identifier("toggleSidebar")
    static let paraPageJump = NSToolbarItem.Identifier("paraPageJump")
    static let pageNavigation = NSToolbarItem.Identifier("pageNavigation")
    static let bookmark = NSToolbarItem.Identifier("bookmark")
    static let layoutToggle = NSToolbarItem.Identifier("layoutToggle")
    static let themeMenu = NSToolbarItem.Identifier("themeMenu")
    static let zoomControls = NSToolbarItem.Identifier("zoomControls")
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
            QuranReaderStore.shared.nextSpread()
        case 124: // Right arrow -> RTL Previous Spread
            QuranReaderStore.shared.previousSpread()
        case 49:  // Space -> Next Spread
            QuranReaderStore.shared.nextSpread()
        default:
            super.keyDown(with: event)
        }
    }
}

final class MainWindowController: NSWindowController, NSToolbarDelegate {
    private let store = QuranReaderStore.shared
    private let splitVC = NSSplitViewController()
    let sidebarVC = SidebarViewController()
    private let mushafVC = MushafViewController()

    private let pageBadgeButton = NSButton(title: "", target: nil, action: nil)
    private var bookmarkButton: NSButton?
    private var layoutButton: NSButton?
    private var jumpButton: NSButton?
    private let jumpPopover = NSPopover()
    private let jumpPopoverVC = ParaPagePopoverController()

    init() {
        let window = MainWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1280, height: 840),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.minSize = NSSize(width: 960, height: 640)
        window.title = "হাফেজী কুরআন শরীফ"
        window.titleVisibility = .visible
        window.toolbarStyle = .unified
        window.center()

        super.init(window: window)

        let sidebarItem = NSSplitViewItem(sidebarWithViewController: sidebarVC)
        sidebarItem.minimumThickness = 260
        sidebarItem.maximumThickness = 360
        sidebarItem.canCollapse = true
        splitVC.addSplitViewItem(sidebarItem)

        let contentItem = NSSplitViewItem(viewController: mushafVC)
        contentItem.minimumThickness = 600
        splitVC.addSplitViewItem(contentItem)

        window.contentViewController = splitVC

        let toolbar = NSToolbar(identifier: "HafeziQuranToolbar")
        toolbar.delegate = self
        toolbar.displayMode = .iconOnly
        toolbar.allowsUserCustomization = false
        window.toolbar = toolbar

        jumpPopover.behavior = .transient
        jumpPopover.contentViewController = jumpPopoverVC
        jumpPopoverVC.onDismiss = { [weak self] in
            self?.jumpPopover.performClose(nil)
        }

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateToolbarState),
            name: .quranStateDidChange,
            object: nil
        )
        updateToolbarState()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - NSToolbarDelegate
    func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] {
        [
            .toggleSidebar,
            .paraPageJump,
            .flexibleSpace,
            .pageNavigation,
            .flexibleSpace,
            .bookmark,
            .layoutToggle,
            .themeMenu,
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
            item.label = "সাইডবার"
            item.toolTip = "সাইডবার দেখান/লুকান"
            item.image = NSImage(systemSymbolName: "sidebar.left", accessibilityDescription: "সাইডবার")
            item.target = splitVC
            item.action = #selector(NSSplitViewController.toggleSidebar(_:))
            return item

        case .paraPageJump:
            let item = NSToolbarItem(itemIdentifier: itemIdentifier)
            item.label = "পারা + পৃষ্ঠা"
            item.toolTip = "পারা ও পৃষ্ঠা দিয়ে খুঁজুন (⌘G)"
            let btn = NSButton(title: "পারা+পৃষ্ঠা", image: NSImage(systemSymbolName: "magnifyingglass", accessibilityDescription: nil)!, target: self, action: #selector(showParaPageJumpPopover))
            btn.bezelStyle = .texturedRounded
            btn.imagePosition = .imageLeading
            self.jumpButton = btn
            item.view = btn
            return item

        case .pageNavigation:
            let item = NSToolbarItem(itemIdentifier: itemIdentifier)
            item.label = "পৃষ্ঠা"

            let nextBtn = NSButton(image: NSImage(systemSymbolName: "chevron.left", accessibilityDescription: "পরবর্তী")!, target: self, action: #selector(nextSpread))
            nextBtn.bezelStyle = .texturedRounded
            nextBtn.toolTip = "পরবর্তী পৃষ্ঠা (←)"

            pageBadgeButton.bezelStyle = .texturedRounded
            pageBadgeButton.font = .systemFont(ofSize: 12, weight: .medium)
            pageBadgeButton.target = self
            pageBadgeButton.action = #selector(showParaPageJumpPopover)
            pageBadgeButton.toolTip = "পারা ও পৃষ্ঠা পরিবর্তন করতে ক্লিক করুন (⌘G)"

            let prevBtn = NSButton(image: NSImage(systemSymbolName: "chevron.right", accessibilityDescription: "পূর্ববর্তী")!, target: self, action: #selector(prevSpread))
            prevBtn.bezelStyle = .texturedRounded
            prevBtn.toolTip = "পূর্ববর্তী পৃষ্ঠা (→)"

            let stack = NSStackView(views: [nextBtn, pageBadgeButton, prevBtn])
            stack.orientation = .horizontal
            stack.spacing = 4
            item.view = stack
            return item

        case .bookmark:
            let item = NSToolbarItem(itemIdentifier: itemIdentifier)
            item.label = "বুকমার্ক"
            item.toolTip = "বুকমার্ক সংরক্ষণ করুন (⌘B)"
            let btn = NSButton(image: NSImage(systemSymbolName: "bookmark", accessibilityDescription: "বুকমার্ক")!, target: self, action: #selector(toggleBookmark))
            btn.bezelStyle = .texturedRounded
            self.bookmarkButton = btn
            item.view = btn
            return item

        case .layoutToggle:
            let item = NSToolbarItem(itemIdentifier: itemIdentifier)
            item.label = "দুই পৃষ্ঠা"
            item.toolTip = "পাশাপাশি দুই পৃষ্ঠা / এক পৃষ্ঠা (⌘D)"
            let btn = NSButton(image: NSImage(systemSymbolName: "book", accessibilityDescription: "দুই পৃষ্ঠা")!, target: self, action: #selector(toggleTwoPageMode))
            btn.bezelStyle = .texturedRounded
            self.layoutButton = btn
            item.view = btn
            return item

        case .themeMenu:
            let item = NSMenuToolbarItem(itemIdentifier: itemIdentifier)
            item.label = "থিম"
            item.toolTip = "পড়ার থিম পরিবর্তন করুন"
            item.image = NSImage(systemSymbolName: "circle.lefthalf.filled", accessibilityDescription: "থিম")
            let menu = NSMenu()
            for (idx, theme) in ReadingTheme.allCases.enumerated() {
                let mi = NSMenuItem(title: theme.label, action: #selector(selectTheme(_:)), keyEquivalent: "")
                mi.target = self
                mi.tag = idx
                mi.image = NSImage(systemSymbolName: theme.symbolName, accessibilityDescription: nil)
                menu.addItem(mi)
            }
            item.menu = menu
            return item

        case .zoomControls:
            let item = NSToolbarItem(itemIdentifier: itemIdentifier)
            item.label = "জুম"
            let seg = NSSegmentedControl(
                images: [
                    NSImage(systemSymbolName: "minus.magnifyingglass", accessibilityDescription: "ছোট করুন")!,
                    NSImage(systemSymbolName: "plus.magnifyingglass", accessibilityDescription: "বড় করুন")!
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
        splitVC.toggleSidebar(nil)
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
            pageBadgeButton.title = "পারা \(BengaliNumber.format(info.para.id)) • পৃষ্ঠা \(BengaliNumber.format(info.pageInPara))/\(BengaliNumber.format(info.para.pageCount))"
        } else if store.currentPage == 1 {
            pageBadgeButton.title = "প্রচ্ছদ (পৃষ্ঠা ১)"
        } else if store.currentPage == 612 {
            pageBadgeButton.title = "খতমে কুরআন দোয়া"
        } else {
            pageBadgeButton.title = "সূচীপত্র (পৃষ্ঠা \(BengaliNumber.format(store.currentPage)))"
        }

        if let surah = store.currentSurah, let info = store.currentParaInfo {
            window?.title = "\(surah.nameBangla) • পারা \(BengaliNumber.format(info.para.id))"
        } else {
            window?.title = "হাফেজী কুরআন শরীফ"
        }

        let bmIcon = store.isCurrentPageBookmarked ? "bookmark.fill" : "bookmark"
        bookmarkButton?.image = NSImage(systemSymbolName: bmIcon, accessibilityDescription: "বুকমার্ক")
        bookmarkButton?.contentTintColor = store.isCurrentPageBookmarked ? .controlAccentColor : nil

        let layoutIcon = store.twoPageMode ? "book" : "doc"
        layoutButton?.image = NSImage(systemSymbolName: layoutIcon, accessibilityDescription: "পৃষ্ঠা মোড")
    }
}
