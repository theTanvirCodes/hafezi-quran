import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windowController: MainWindowController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        setupMainMenu()
        let wc = MainWindowController()
        self.windowController = wc
        wc.showWindow(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        // App Menu
        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "হাফেজী কুরআন সম্পর্কে", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "অন্য পিডিএফ খুলুন...", action: #selector(openCustomPDF), keyEquivalent: "o")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "বন্ধ করুন", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // Edit Menu (needed for copy/paste in search fields!)
        let editMenuItem = NSMenuItem()
        let editMenu = NSMenu(title: "এডিট")
        editMenu.addItem(withTitle: "কাট", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "কপি", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "পেস্ট", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "সব সিলেক্ট করুন", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        // Navigation Menu
        let navMenuItem = NSMenuItem()
        let navMenu = NSMenu(title: "নেভিগেশন")
        navMenu.addItem(withTitle: "পারা ও পৃষ্ঠা দিয়ে খুঁজুন...", action: #selector(openJumpPopover), keyEquivalent: "g")
        navMenu.addItem(withTitle: "সূরা খুঁজুন...", action: #selector(focusSurahSearch), keyEquivalent: "f")
        navMenu.addItem(.separator())
        navMenu.addItem(withTitle: "সূরা ইনডেক্স", action: #selector(showSurahTab), keyEquivalent: "1")
        navMenu.addItem(withTitle: "পারা ইনডেক্স", action: #selector(showParaTab), keyEquivalent: "2")
        navMenu.addItem(withTitle: "পারা + পৃষ্ঠা সার্চ", action: #selector(showParaPageTab), keyEquivalent: "3")
        navMenu.addItem(withTitle: "বুকমার্ক তালিকা", action: #selector(showBookmarksTab), keyEquivalent: "4")
        navMenu.addItem(.separator())
        navMenu.addItem(withTitle: "বুকমার্ক সংরক্ষণ/মুছুন", action: #selector(toggleBookmark), keyEquivalent: "b")
        navMenuItem.submenu = navMenu
        mainMenu.addItem(navMenuItem)

        // View Menu
        let viewMenuItem = NSMenuItem()
        let viewMenu = NSMenu(title: "ভিউ")
        viewMenu.addItem(withTitle: "সাইডবার দেখান/লুকান", action: #selector(toggleSidebar), keyEquivalent: "s")
        viewMenu.addItem(withTitle: "পাশাপাশি দুই পৃষ্ঠা / এক পৃষ্ঠা", action: #selector(toggleTwoPage), keyEquivalent: "d")
        viewMenu.addItem(.separator())
        viewMenu.addItem(withTitle: "বড় করুন (Zoom In)", action: #selector(zoomIn), keyEquivalent: "+")
        viewMenu.addItem(withTitle: "ছোট করুন (Zoom Out)", action: #selector(zoomOut), keyEquivalent: "-")
        viewMenu.addItem(withTitle: "আসল সাইজ (100%)", action: #selector(resetZoom), keyEquivalent: "0")
        viewMenu.addItem(.separator())
        let fs = NSMenuItem(title: "ফুল স্ক্রিন", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fs.keyEquivalentModifierMask = [.command, .control]
        viewMenu.addItem(fs)
        viewMenuItem.submenu = viewMenu
        mainMenu.addItem(viewMenuItem)

        NSApp.mainMenu = mainMenu
    }

    @objc private func openCustomPDF() { QuranReaderStore.shared.openCustomPDF() }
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
