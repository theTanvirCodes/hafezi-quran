import AppKit

final class SidebarViewController: NSViewController {
    enum Tab: Int {
        case surah = 0
        case para = 1
        case paraPage = 2
        case bookmarks = 3
    }

    private let store = QuranReaderStore.shared
    private let bgEffect = NSVisualEffectView()
    private let segmentedControl = NSSegmentedControl(labels: ["সূরা", "পারা", "পারা+পৃষ্ঠা", "বুকমার্ক"], trackingMode: .selectOne, target: nil, action: nil)
    private let contentContainer = NSView()

    // Tab 0: Surah Index
    private let surahContainer = NSView()
    private let surahSearchField = NSSearchField()
    private let surahScroll = NSScrollView()
    private let surahTable = NSTableView()
    private var filteredSurahs: [SurahInfo] = QuranData.surahs

    // Tab 1: Para Index
    private let paraScroll = NSScrollView()
    private let paraTable = NSTableView()

    // Tab 2: Para + Page Search
    private let paraPageScroll = NSScrollView()
    private let quickJumpField = NSTextField()
    private let quickPreviewLabel = NSTextField(wrappingLabelWithString: "")
    private let paraPopup = NSPopUpButton()
    private let pageInParaField = NSTextField()
    private let pageGridStack = NSStackView()
    private var selectedParaId: Int = 1

    // Tab 3: Bookmarks
    private let bookmarkScroll = NSScrollView()
    private let bookmarkTable = NSTableView()
    private let emptyBookmarkLabel = NSTextField(wrappingLabelWithString: "কোনো বুকমার্ক নেই।\nটুলবারের বুকমার্ক বাটনে ক্লিক করে (⌘B) বর্তমান পৃষ্ঠা সংরক্ষণ করুন।")

    override func loadView() {
        bgEffect.material = .sidebar
        bgEffect.blendingMode = .behindWindow
        bgEffect.state = .active
        bgEffect.frame = NSRect(x: 0, y: 0, width: 290, height: 740)
        self.view = bgEffect
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupHeader()
        setupSurahTab()
        setupParaTab()
        setupParaPageTab()
        setupBookmarksTab()
        selectTab(.surah)

        NotificationCenter.default.addObserver(self, selector: #selector(handleStateChange), name: .quranStateDidChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBookmarksChange), name: .quranBookmarksDidChange, object: nil)
    }

    func selectTab(_ tab: Tab) {
        segmentedControl.selectedSegment = tab.rawValue
        surahContainer.isHidden = (tab != .surah)
        paraScroll.isHidden = (tab != .para)
        paraPageScroll.isHidden = (tab != .paraPage)
        bookmarkScroll.isHidden = (tab != .bookmarks)
        emptyBookmarkLabel.isHidden = (tab != .bookmarks) || !store.bookmarks.isEmpty
    }

    func focusSurahSearch() {
        selectTab(.surah)
        view.window?.makeFirstResponder(surahSearchField)
    }

    private func setupHeader() {
        segmentedControl.translatesAutoresizingMaskIntoConstraints = false
        segmentedControl.segmentStyle = .automatic
        segmentedControl.controlSize = .regular
        segmentedControl.target = self
        segmentedControl.action = #selector(tabChanged(_:))
        view.addSubview(segmentedControl)

        let divider = NSBox()
        divider.translatesAutoresizingMaskIntoConstraints = false
        divider.boxType = .separator
        view.addSubview(divider)

        contentContainer.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(contentContainer)

        NSLayoutConstraint.activate([
            segmentedControl.topAnchor.constraint(equalTo: view.topAnchor, constant: 10),
            segmentedControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            segmentedControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),

            divider.topAnchor.constraint(equalTo: segmentedControl.bottomAnchor, constant: 10),
            divider.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: view.trailingAnchor),

            contentContainer.topAnchor.constraint(equalTo: divider.bottomAnchor),
            contentContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            contentContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            contentContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }

    @objc private func tabChanged(_ sender: NSSegmentedControl) {
        if let tab = Tab(rawValue: sender.selectedSegment) {
            selectTab(tab)
        }
    }

    // MARK: - Surah Tab
    private func setupSurahTab() {
        surahContainer.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.addSubview(surahContainer)

        surahSearchField.translatesAutoresizingMaskIntoConstraints = false
        surahSearchField.placeholderString = "সূরা খুঁজুন (নাম বা নম্বর)..."
        surahSearchField.target = self
        surahSearchField.action = #selector(surahSearchChanged(_:))
        surahSearchField.sendsSearchStringImmediately = true
        surahContainer.addSubview(surahSearchField)

        configureTable(surahTable, in: surahScroll, tag: 1)
        surahContainer.addSubview(surahScroll)

        NSLayoutConstraint.activate([
            surahContainer.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            surahContainer.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            surahContainer.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            surahContainer.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),

            surahSearchField.topAnchor.constraint(equalTo: surahContainer.topAnchor, constant: 8),
            surahSearchField.leadingAnchor.constraint(equalTo: surahContainer.leadingAnchor, constant: 10),
            surahSearchField.trailingAnchor.constraint(equalTo: surahContainer.trailingAnchor, constant: -10),

            surahScroll.topAnchor.constraint(equalTo: surahSearchField.bottomAnchor, constant: 8),
            surahScroll.leadingAnchor.constraint(equalTo: surahContainer.leadingAnchor),
            surahScroll.trailingAnchor.constraint(equalTo: surahContainer.trailingAnchor),
            surahScroll.bottomAnchor.constraint(equalTo: surahContainer.bottomAnchor)
        ])
    }

    @objc private func surahSearchChanged(_ sender: NSSearchField) {
        let q = sender.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty {
            filteredSurahs = QuranData.surahs
        } else {
            let norm = BengaliNumber.normalizeDigits(q).lowercased()
            filteredSurahs = QuranData.surahs.filter {
                String($0.id) == norm ||
                $0.nameBangla.localizedCaseInsensitiveContains(q) ||
                $0.nameEnglish.localizedCaseInsensitiveContains(norm) ||
                $0.nameArabic.contains(q)
            }
        }
        surahTable.reloadData()
    }

    // MARK: - Para Tab
    private func setupParaTab() {
        configureTable(paraTable, in: paraScroll, tag: 2)
        contentContainer.addSubview(paraScroll)

        NSLayoutConstraint.activate([
            paraScroll.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            paraScroll.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            paraScroll.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            paraScroll.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor)
        ])
    }

    // MARK: - Para + Page Tab
    private func setupParaPageTab() {
        paraPageScroll.translatesAutoresizingMaskIntoConstraints = false
        paraPageScroll.drawsBackground = false
        paraPageScroll.hasVerticalScroller = true
        paraPageScroll.borderType = .noBorder
        contentContainer.addSubview(paraPageScroll)

        let doc = NSView()
        doc.translatesAutoresizingMaskIntoConstraints = false
        paraPageScroll.documentView = doc

        let mainStack = NSStackView()
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        mainStack.orientation = .vertical
        mainStack.alignment = .leading
        mainStack.spacing = 12
        doc.addSubview(mainStack)

        let quickTitle = NSTextField(labelWithString: "দ্রুত সার্চ (পারা + পৃষ্ঠা)")
        quickTitle.font = .systemFont(ofSize: 12, weight: .semibold)
        quickTitle.textColor = .secondaryLabelColor
        mainStack.addArrangedSubview(quickTitle)

        let quickRow = NSStackView()
        quickRow.orientation = .horizontal
        quickRow.spacing = 6

        quickJumpField.placeholderString = "যেমন: ১২ ৫ অথবা 12:5"
        quickJumpField.target = self
        quickJumpField.action = #selector(submitQuickJump)
        NotificationCenter.default.addObserver(self, selector: #selector(quickTextDidChange), name: NSControl.textDidChangeNotification, object: quickJumpField)

        let goBtn = NSButton(title: "যান", target: self, action: #selector(submitQuickJump))
        goBtn.bezelStyle = .rounded
        goBtn.keyEquivalent = "\r"

        quickRow.addArrangedSubview(quickJumpField)
        quickRow.addArrangedSubview(goBtn)
        mainStack.addArrangedSubview(quickRow)
        quickRow.widthAnchor.constraint(equalTo: mainStack.widthAnchor).isActive = true

        quickPreviewLabel.font = .systemFont(ofSize: 11)
        quickPreviewLabel.textColor = .secondaryLabelColor
        quickPreviewLabel.stringValue = "পারা ও পৃষ্ঠা একসাথে লিখুন (যেমন: ১৫ ৩) অথবা সরাসরি পৃষ্ঠা নম্বর।"
        mainStack.addArrangedSubview(quickPreviewLabel)

        let sep = NSBox()
        sep.boxType = .separator
        mainStack.addArrangedSubview(sep)
        sep.widthAnchor.constraint(equalTo: mainStack.widthAnchor).isActive = true

        let pickerTitle = NSTextField(labelWithString: "পারা নির্বাচন করুন (১–৩০)")
        pickerTitle.font = .systemFont(ofSize: 12, weight: .semibold)
        pickerTitle.textColor = .secondaryLabelColor
        mainStack.addArrangedSubview(pickerTitle)

        paraPopup.removeAllItems()
        for p in QuranData.paras {
            paraPopup.addItem(withTitle: "পারা \(BengaliNumber.format(p.id)) — \(p.nameBangla)")
        }
        paraPopup.target = self
        paraPopup.action = #selector(paraPopupChanged(_:))
        mainStack.addArrangedSubview(paraPopup)
        paraPopup.widthAnchor.constraint(equalTo: mainStack.widthAnchor).isActive = true

        let manualRow = NSStackView()
        manualRow.orientation = .horizontal
        manualRow.spacing = 8
        let pageLabel = NSTextField(labelWithString: "পৃষ্ঠা নম্বর:")
        pageLabel.font = .systemFont(ofSize: 12)
        pageInParaField.stringValue = "1"
        pageInParaField.alignment = .center
        pageInParaField.target = self
        pageInParaField.action = #selector(submitManualParaPage)
        pageInParaField.widthAnchor.constraint(equalToConstant: 56).isActive = true
        let jumpManualBtn = NSButton(title: "এই পৃষ্ঠায় যান", target: self, action: #selector(submitManualParaPage))
        jumpManualBtn.bezelStyle = .rounded
        manualRow.addArrangedSubview(pageLabel)
        manualRow.addArrangedSubview(pageInParaField)
        manualRow.addArrangedSubview(jumpManualBtn)
        mainStack.addArrangedSubview(manualRow)

        let gridTitle = NSTextField(labelWithString: "অথবা নিচের পৃষ্ঠায় ক্লিক করুন:")
        gridTitle.font = .systemFont(ofSize: 11, weight: .medium)
        gridTitle.textColor = .secondaryLabelColor
        mainStack.addArrangedSubview(gridTitle)

        pageGridStack.orientation = .vertical
        pageGridStack.alignment = .leading
        pageGridStack.spacing = 6
        mainStack.addArrangedSubview(pageGridStack)
        pageGridStack.widthAnchor.constraint(equalTo: mainStack.widthAnchor).isActive = true

        NSLayoutConstraint.activate([
            paraPageScroll.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            paraPageScroll.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            paraPageScroll.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            paraPageScroll.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),

            doc.topAnchor.constraint(equalTo: paraPageScroll.contentView.topAnchor),
            doc.leadingAnchor.constraint(equalTo: paraPageScroll.contentView.leadingAnchor),
            doc.trailingAnchor.constraint(equalTo: paraPageScroll.contentView.trailingAnchor),

            mainStack.topAnchor.constraint(equalTo: doc.topAnchor, constant: 14),
            mainStack.leadingAnchor.constraint(equalTo: doc.leadingAnchor, constant: 12),
            mainStack.trailingAnchor.constraint(equalTo: doc.trailingAnchor, constant: -12),
            mainStack.bottomAnchor.constraint(equalTo: doc.bottomAnchor, constant: -16)
        ])

        rebuildPageGrid()
    }

    @objc private func quickTextDidChange() {
        let text = quickJumpField.stringValue
        if let parsed = QuranData.parseQuickJump(text) {
            quickPreviewLabel.textColor = .controlAccentColor
            switch parsed {
            case let .paraPage(para, pageInPara, pdfPage):
                let surah = QuranData.surah(forPDFPage: pdfPage)?.nameBangla ?? ""
                quickPreviewLabel.stringValue = "→ পারা \(BengaliNumber.format(para.id)), পৃষ্ঠা \(BengaliNumber.format(pageInPara))/\(BengaliNumber.format(para.pageCount)) (\(surah) • মূল পৃষ্ঠা \(BengaliNumber.format(pdfPage)))"
            case let .directPage(pdfPage):
                let surah = QuranData.surah(forPDFPage: pdfPage)?.nameBangla ?? ""
                quickPreviewLabel.stringValue = "→ মূল পৃষ্ঠা \(BengaliNumber.format(pdfPage)) (\(surah))"
            }
        } else {
            quickPreviewLabel.textColor = .secondaryLabelColor
            quickPreviewLabel.stringValue = "পারা ও পৃষ্ঠা একসাথে লিখুন (যেমন: ১৫ ৩) অথবা সরাসরি পৃষ্ঠা নম্বর।"
        }
    }

    @objc private func submitQuickJump() {
        guard let parsed = QuranData.parseQuickJump(quickJumpField.stringValue) else { return }
        switch parsed {
        case let .paraPage(para, pageInPara, _):
            selectedParaId = para.id
            paraPopup.selectItem(at: para.id - 1)
            pageInParaField.stringValue = String(pageInPara)
            store.goToPara(para, pageInPara: pageInPara)
            rebuildPageGrid()
        case let .directPage(pdfPage):
            store.goToPage(pdfPage, highlight: true)
        }
    }

    @objc private func paraPopupChanged(_ sender: NSPopUpButton) {
        selectedParaId = sender.indexOfSelectedItem + 1
        rebuildPageGrid()
    }

    @objc private func submitManualParaPage() {
        let para = QuranData.paras[max(0, min(29, selectedParaId - 1))]
        let norm = BengaliNumber.normalizeDigits(pageInParaField.stringValue)
        let pageNum = Int(norm.trimmingCharacters(in: .whitespaces)) ?? 1
        store.goToPara(para, pageInPara: pageNum)
    }

    private func rebuildPageGrid() {
        for sub in pageGridStack.arrangedSubviews {
            pageGridStack.removeArrangedSubview(sub)
            sub.removeFromSuperview()
        }

        let para = QuranData.paras[max(0, min(29, selectedParaId - 1))]
        let cols = 5
        var rowStack: NSStackView?

        for p in 1...para.pageCount {
            if (p - 1) % cols == 0 {
                let row = NSStackView()
                row.orientation = .horizontal
                row.distribution = .fillEqually
                row.spacing = 6
                pageGridStack.addArrangedSubview(row)
                row.widthAnchor.constraint(equalTo: pageGridStack.widthAnchor).isActive = true
                rowStack = row
            }

            let btn = NSButton(title: BengaliNumber.format(p), target: self, action: #selector(gridPageClicked(_:)))
            btn.tag = p
            btn.bezelStyle = .rounded
            btn.font = .systemFont(ofSize: 12, weight: .medium)
            let targetPDF = para.pdfPage(forPageInPara: p)
            if store.currentPage == targetPDF {
                btn.contentTintColor = .controlAccentColor
            }
            btn.toolTip = "পারা \(BengaliNumber.format(para.id)), পৃষ্ঠা \(BengaliNumber.format(p)) (মূল পৃষ্ঠা \(BengaliNumber.format(targetPDF)))"
            rowStack?.addArrangedSubview(btn)
        }
    }

    @objc private func gridPageClicked(_ sender: NSButton) {
        let para = QuranData.paras[max(0, min(29, selectedParaId - 1))]
        pageInParaField.stringValue = String(sender.tag)
        store.goToPara(para, pageInPara: sender.tag)
    }

    // MARK: - Bookmarks Tab
    private func setupBookmarksTab() {
        configureTable(bookmarkTable, in: bookmarkScroll, tag: 3)
        contentContainer.addSubview(bookmarkScroll)

        emptyBookmarkLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyBookmarkLabel.alignment = .center
        emptyBookmarkLabel.font = .systemFont(ofSize: 12)
        emptyBookmarkLabel.textColor = .secondaryLabelColor
        contentContainer.addSubview(emptyBookmarkLabel)

        NSLayoutConstraint.activate([
            bookmarkScroll.topAnchor.constraint(equalTo: contentContainer.topAnchor),
            bookmarkScroll.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor),
            bookmarkScroll.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor),
            bookmarkScroll.bottomAnchor.constraint(equalTo: contentContainer.bottomAnchor),

            emptyBookmarkLabel.centerXAnchor.constraint(equalTo: contentContainer.centerXAnchor),
            emptyBookmarkLabel.centerYAnchor.constraint(equalTo: contentContainer.centerYAnchor),
            emptyBookmarkLabel.leadingAnchor.constraint(equalTo: contentContainer.leadingAnchor, constant: 20),
            emptyBookmarkLabel.trailingAnchor.constraint(equalTo: contentContainer.trailingAnchor, constant: -20)
        ])
    }

    private func configureTable(_ table: NSTableView, in scroll: NSScrollView, tag: Int) {
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.borderType = .noBorder

        let col = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("main"))
        col.resizingMask = .autoresizingMask
        table.addTableColumn(col)
        table.headerView = nil
        table.backgroundColor = .clear
        table.rowHeight = 50
        table.style = .sourceList
        table.tag = tag
        table.dataSource = self
        table.delegate = self
        table.target = self
        table.action = #selector(tableClicked(_:))

        scroll.documentView = table
    }

    @objc private func tableClicked(_ sender: NSTableView) {
        let row = sender.clickedRow >= 0 ? sender.clickedRow : sender.selectedRow
        guard row >= 0 else { return }

        switch sender.tag {
        case 1:
            guard row < filteredSurahs.count else { return }
            store.goToSurah(filteredSurahs[row])
        case 2:
            guard row < QuranData.paras.count else { return }
            store.goToPara(QuranData.paras[row], pageInPara: 1)
        case 3:
            guard row < store.bookmarks.count else { return }
            store.goToPage(store.bookmarks[row].pdfPage, highlight: true)
        default:
            break
        }
    }

    @objc private func removeBookmarkClicked(_ sender: NSButton) {
        let idx = sender.tag
        guard idx >= 0 && idx < store.bookmarks.count else { return }
        store.removeBookmark(store.bookmarks[idx])
    }

    @objc private func handleStateChange() {
        surahTable.reloadData()
        paraTable.reloadData()
        rebuildPageGrid()
    }

    @objc private func handleBookmarksChange() {
        bookmarkTable.reloadData()
        if segmentedControl.selectedSegment == Tab.bookmarks.rawValue {
            emptyBookmarkLabel.isHidden = !store.bookmarks.isEmpty
        }
    }
}

extension SidebarViewController: NSTableViewDataSource, NSTableViewDelegate {
    func numberOfRows(in tableView: NSTableView) -> Int {
        switch tableView.tag {
        case 1: return filteredSurahs.count
        case 2: return QuranData.paras.count
        case 3: return store.bookmarks.count
        default: return 0
        }
    }

    func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        switch tableView.tag {
        case 1:
            let surah = filteredSurahs[row]
            let isActive = store.currentSurah?.id == surah.id
            return makeIndexCell(
                badge: BengaliNumber.format(surah.id),
                title: surah.nameBangla,
                subtitle: "পারা \(surah.paraLabel) • পৃষ্ঠা \(BengaliNumber.format(surah.startPage))",
                trailingArabic: surah.nameArabic,
                isActive: isActive
            )
        case 2:
            let para = QuranData.paras[row]
            let isActive = store.currentParaInfo?.para.id == para.id
            return makeIndexCell(
                badge: BengaliNumber.format(para.id),
                title: "পারা \(BengaliNumber.format(para.id)) — \(para.nameBangla)",
                subtitle: "পৃষ্ঠা \(BengaliNumber.format(para.startPage))–\(BengaliNumber.format(para.endPage)) • \(BengaliNumber.format(para.pageCount)) পৃষ্ঠা",
                trailingArabic: para.nameArabic,
                isActive: isActive
            )
        case 3:
            let bm = store.bookmarks[row]
            return makeBookmarkCell(bookmark: bm, index: row)
        default:
            return nil
        }
    }

    private func makeIndexCell(badge: String, title: String, subtitle: String, trailingArabic: String, isActive: Bool) -> NSView {
        let cell = NSView()

        let badgeLabel = NSTextField(labelWithString: badge)
        badgeLabel.translatesAutoresizingMaskIntoConstraints = false
        badgeLabel.alignment = .center
        badgeLabel.font = .systemFont(ofSize: 11, weight: .bold)
        badgeLabel.textColor = isActive ? .white : .secondaryLabelColor
        badgeLabel.wantsLayer = true
        badgeLabel.layer?.cornerRadius = 13
        badgeLabel.layer?.backgroundColor = (isActive ? NSColor.controlAccentColor : NSColor.secondaryLabelColor.withAlphaComponent(0.15)).cgColor

        let titleLabel = NSTextField(labelWithString: title)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = .systemFont(ofSize: 13, weight: isActive ? .semibold : .medium)
        titleLabel.textColor = .labelColor
        titleLabel.lineBreakMode = .byTruncatingTail

        let subLabel = NSTextField(labelWithString: subtitle)
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.font = .systemFont(ofSize: 10.5)
        subLabel.textColor = .secondaryLabelColor
        subLabel.lineBreakMode = .byTruncatingTail

        let arabicLabel = NSTextField(labelWithString: trailingArabic)
        arabicLabel.translatesAutoresizingMaskIntoConstraints = false
        arabicLabel.font = .systemFont(ofSize: 14, weight: .medium)
        arabicLabel.textColor = isActive ? .controlAccentColor : .secondaryLabelColor
        arabicLabel.alignment = .right
        arabicLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        cell.addSubview(badgeLabel)
        cell.addSubview(titleLabel)
        cell.addSubview(subLabel)
        cell.addSubview(arabicLabel)

        NSLayoutConstraint.activate([
            badgeLabel.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 6),
            badgeLabel.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
            badgeLabel.widthAnchor.constraint(equalToConstant: 26),
            badgeLabel.heightAnchor.constraint(equalToConstant: 26),

            arabicLabel.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -8),
            arabicLabel.centerYAnchor.constraint(equalTo: cell.centerYAnchor),

            titleLabel.leadingAnchor.constraint(equalTo: badgeLabel.trailingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: arabicLabel.leadingAnchor, constant: -6),
            titleLabel.topAnchor.constraint(equalTo: cell.topAnchor, constant: 8),

            subLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subLabel.trailingAnchor.constraint(lessThanOrEqualTo: arabicLabel.leadingAnchor, constant: -6),
            subLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2)
        ])

        return cell
    }

    private func makeBookmarkCell(bookmark: QuranBookmark, index: Int) -> NSView {
        let cell = NSView()

        let titleLabel = NSTextField(labelWithString: bookmark.title)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = .systemFont(ofSize: 13, weight: .semibold)
        titleLabel.lineBreakMode = .byTruncatingTail

        let subLabel = NSTextField(labelWithString: bookmark.subtitle)
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.font = .systemFont(ofSize: 10.5)
        subLabel.textColor = .secondaryLabelColor
        subLabel.lineBreakMode = .byTruncatingTail

        let delBtn = NSButton(image: NSImage(systemSymbolName: "trash", accessibilityDescription: "মুছুন")!, target: self, action: #selector(removeBookmarkClicked(_:)))
        delBtn.translatesAutoresizingMaskIntoConstraints = false
        delBtn.isBordered = false
        delBtn.tag = index
        delBtn.contentTintColor = .secondaryLabelColor

        cell.addSubview(titleLabel)
        cell.addSubview(subLabel)
        cell.addSubview(delBtn)

        NSLayoutConstraint.activate([
            delBtn.trailingAnchor.constraint(equalTo: cell.trailingAnchor, constant: -8),
            delBtn.centerYAnchor.constraint(equalTo: cell.centerYAnchor),
            delBtn.widthAnchor.constraint(equalToConstant: 24),

            titleLabel.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 10),
            titleLabel.trailingAnchor.constraint(equalTo: delBtn.leadingAnchor, constant: -6),
            titleLabel.topAnchor.constraint(equalTo: cell.topAnchor, constant: 8),

            subLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            subLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2)
        ])

        return cell
    }
}
