import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windowController: MainWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMainMenu()
        NotificationCenter.default.addObserver(self, selector: #selector(languageChanged), name: .appLanguageDidChange, object: nil)
        let wc = MainWindowController()
        self.windowController = wc
        wc.showWindow(nil)
        wc.window?.makeFirstResponder(nil) // so the arrow keys turn pages right away, not the search field
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    @objc private func languageChanged() {
        setupMainMenu()
        windowController?.rebuildInterface()
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // App Menu
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: L.about, action: #selector(showAbout), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L.openPDF, action: #selector(openCustomPDF), keyEquivalent: "o")
        appMenu.addItem(.separator())
        let languageItem = NSMenuItem(title: L.language, action: nil, keyEquivalent: "")
        let languageMenu = NSMenu()
        for item in LanguageMenu.items() { languageMenu.addItem(item) }
        languageItem.submenu = languageMenu
        appMenu.addItem(languageItem)
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: L.quit, action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // Edit Menu (needed for copy/paste in search fields!)
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: L.edit)
        editMenu.addItem(withTitle: L.cut, action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: L.copy, action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: L.paste, action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: L.selectAll, action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        // Navigation Menu
        let navMenuItem = NSMenuItem()
        let navMenu = NSMenu(title: L.navigation)
        navMenu.addItem(withTitle: L.findByParaPage + "...", action: #selector(openJumpPopover), keyEquivalent: "g")
        navMenu.addItem(withTitle: L.findSurah + "...", action: #selector(focusSurahSearch), keyEquivalent: "f")
        navMenu.addItem(.separator())
        navMenu.addItem(withTitle: L.surahIndex, action: #selector(showSurahTab), keyEquivalent: "1")
        navMenu.addItem(withTitle: L.paraIndex, action: #selector(showParaTab), keyEquivalent: "2")
        navMenu.addItem(withTitle: L.paraPageSearch, action: #selector(showParaPageTab), keyEquivalent: "3")
        navMenu.addItem(withTitle: L.bookmarkList, action: #selector(showBookmarksTab), keyEquivalent: "4")
        navMenu.addItem(.separator())
        navMenu.addItem(withTitle: L.toggleBookmark, action: #selector(toggleBookmark), keyEquivalent: "b")
        navMenuItem.submenu = navMenu
        mainMenu.addItem(navMenuItem)

        // View Menu
        let viewMenuItem = NSMenuItem()
        let viewMenu = NSMenu(title: L.view)
        viewMenu.addItem(withTitle: L.toggleSidebar, action: #selector(toggleSidebar), keyEquivalent: "s")
        viewMenu.addItem(withTitle: L.toggleTwoPages, action: #selector(toggleTwoPage), keyEquivalent: "d")
        viewMenu.addItem(.separator())
        viewMenu.addItem(withTitle: L.zoomIn, action: #selector(zoomIn), keyEquivalent: "+")
        viewMenu.addItem(withTitle: L.zoomOut, action: #selector(zoomOut), keyEquivalent: "-")
        viewMenu.addItem(withTitle: L.actualSize, action: #selector(resetZoom), keyEquivalent: "0")
        viewMenu.addItem(.separator())
        let fs = NSMenuItem(title: L.fullScreen, action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fs.keyEquivalentModifierMask = [.command, .control]
        viewMenu.addItem(fs)
        viewMenuItem.submenu = viewMenu
        mainMenu.addItem(viewMenuItem)

        NSApp.mainMenu = mainMenu
    }

    /// Names the makers of the bundled fonts, which the terms of the Arabic one require.
    @objc private func showAbout() {
        let centred = NSMutableParagraphStyle()
        centred.alignment = .center
        let credits = NSAttributedString(
            string: """
            \(L.fontCredits)
            Purno: Bangladesh Computer Council, ICT Division
            https://purno.app/font
            Indopak Nastaleeq font by Ayman Siddiqui
            https://quranwbw.com
            """,
            attributes: [.font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.labelColor, .paragraphStyle: centred]
        )
        NSApp.orderFrontStandardAboutPanel(options: [.applicationName: L.appTitle, .credits: credits])
    }

    @objc private func openCustomPDF() { QuranReaderStore.shared.choosePDF() }
    @objc private func openJumpPopover() { windowController?.showParaPageJumpPopover() }
    @objc private func focusSurahSearch() { windowController?.sidebarVC.focusSurahSearch() }
    @objc private func showSurahTab() { windowController?.sidebarVC.selectTab(.surah) }
    @objc private func showParaTab() { windowController?.sidebarVC.selectTab(.para) }
    @objc private func showParaPageTab() { windowController?.sidebarVC.selectTab(.paraPage) }
    @objc private func showBookmarksTab() { windowController?.sidebarVC.selectTab(.bookmarks) }
    @objc private func toggleBookmark() { QuranReaderStore.shared.toggleBookmark() }
    @objc private func toggleSidebar() { windowController?.toggleSidebar() }
    @objc private func toggleTwoPage() { QuranReaderStore.shared.toggleTwoPageMode() }
    @objc private func zoomIn() { QuranReaderStore.shared.zoomIn() }
    @objc private func zoomOut() { QuranReaderStore.shared.zoomOut() }
    @objc private func resetZoom() { QuranReaderStore.shared.resetZoom() }
}

let app = NSApplication.shared
app.setActivationPolicy(.regular)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
