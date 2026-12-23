import AppKit

final class SidebarViewController: NSViewController {
    enum Tab: Int {
        case surah = 0
        case para = 1
        case paraPage = 2
        case bookmarks = 3
    }

    private let store = QuranReaderStore.shared
    private let segmentedControl = NSSegmentedControl(labels: [L.tabSurah, L.tabPara, L.tabParaPage, L.tabBookmarks], trackingMode: .selectOne, target: nil, action: nil)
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
    private let emptyBookmarkLabel = NSTextField(wrappingLabelWithString: L.noBookmarks)

    override func loadView() {
        view = ChromeView(frame: NSRect(x: 0, y: 0, width: 290, height: 740))
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupHeader()
        setupSurahTab()
        setupParaTab()
        setupParaPageTab()
        setupBookmarksTab()
        selectTab(.surah)
        view.applyLanguageDirection()

        NotificationCenter.default.addObserver(self, selector: #selector(handleStateChange), name: .quranStateDidChange, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(handleBookmarksChange), name: .quranBookmarksDidChange, object: nil)
    }

    var selectedTab: Tab { Tab(rawValue: segmentedControl.selectedSegment) ?? .surah }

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
        segmentedControl.font = UIFont.of(12)
        segmentedControl.segmentDistribution = .fillProportionally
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
            segmentedControl.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            segmentedControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            segmentedControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),

            divider.topAnchor.constraint(equalTo: segmentedControl.bottomAnchor, constant: 12),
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
        surahSearchField.font = UIFont.of(12)
        surahSearchField.placeholderString = L.searchSurah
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

            surahSearchField.topAnchor.constraint(equalTo: surahContainer.topAnchor, constant: 12),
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
            let norm = LocalNumber.normalizeDigits(q).lowercased()
            filteredSurahs = QuranData.surahs.filter {
                String($0.id) == norm ||
                $0.nameBangla.localizedCaseInsensitiveContains(q) ||
                $0.nameEnglish.localizedCaseInsensitiveContains(norm) ||
                $0.nameArabic.localizedStandardContains(q)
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

        let doc = FlippedView() // keeps the form at the top instead of the bottom
        doc.translatesAutoresizingMaskIntoConstraints = false
        paraPageScroll.documentView = doc

        let mainStack = NSStackView()
        mainStack.translatesAutoresizingMaskIntoConstraints = false
        mainStack.orientation = .vertical
        mainStack.alignment = .leading
        mainStack.spacing = 8 // inside a group; the groups are set apart below
        doc.addSubview(mainStack)

        let quickTitle = NSTextField(labelWithString: L.quickSearch)
        quickTitle.font = UIFont.of(12, bold: true)
        quickTitle.textColor = .secondaryLabelColor
        mainStack.addArrangedSubview(quickTitle)

        let quickRow = NSStackView()
        quickRow.orientation = .horizontal
        quickRow.spacing = 8

        quickJumpField.font = UIFont.of(12)
        quickJumpField.placeholderString = L.quickPlaceholder
        quickJumpField.target = self
        quickJumpField.action = #selector(submitQuickJump)
        NotificationCenter.default.addObserver(self, selector: #selector(quickTextDidChange), name: NSControl.textDidChangeNotification, object: quickJumpField)

        let goBtn = NSButton(title: L.go, target: self, action: #selector(submitQuickJump))
        goBtn.bezelStyle = .rounded
        goBtn.font = UIFont.of(12)
        goBtn.keyEquivalent = "\r"

        quickRow.addArrangedSubview(quickJumpField)
        quickRow.addArrangedSubview(goBtn)
        mainStack.addArrangedSubview(quickRow)
        quickRow.widthAnchor.constraint(equalTo: mainStack.widthAnchor).isActive = true

        quickPreviewLabel.font = UIFont.of(11)
        quickPreviewLabel.textColor = .secondaryLabelColor
        quickPreviewLabel.stringValue = L.quickHint
        mainStack.addArrangedSubview(quickPreviewLabel)

        let sep = NSBox()
        sep.boxType = .separator
        mainStack.addArrangedSubview(sep)
        sep.widthAnchor.constraint(equalTo: mainStack.widthAnchor).isActive = true

        let pickerTitle = NSTextField(labelWithString: L.choosePara)
        pickerTitle.font = UIFont.of(12, bold: true)
        pickerTitle.textColor = .secondaryLabelColor
        mainStack.addArrangedSubview(pickerTitle)

        paraPopup.removeAllItems()
        paraPopup.font = UIFont.of(12)
        paraPopup.menu?.font = UIFont.of(12)
        for p in QuranData.paras {
            paraPopup.addItem(withTitle: p.fullTitle)
        }
        paraPopup.target = self
        paraPopup.action = #selector(paraPopupChanged(_:))
        mainStack.addArrangedSubview(paraPopup)
        paraPopup.widthAnchor.constraint(equalTo: mainStack.widthAnchor).isActive = true

        let manualRow = NSStackView()
        manualRow.orientation = .horizontal
        manualRow.spacing = 8
        let pageLabel = NSTextField(labelWithString: L.pageNumber)
        pageLabel.font = UIFont.of(12)
        pageInParaField.font = UIFont.of(12)
        pageInParaField.stringValue = LocalNumber.format(1)
        pageInParaField.alignment = .center
        pageInParaField.target = self
        pageInParaField.action = #selector(submitManualParaPage)
        pageInParaField.widthAnchor.constraint(equalToConstant: 56).isActive = true
        let jumpManualBtn = NSButton(title: L.goToThisPage, target: self, action: #selector(submitManualParaPage))
        jumpManualBtn.bezelStyle = .rounded
        jumpManualBtn.font = UIFont.of(12)
        manualRow.addArrangedSubview(pageLabel)
        manualRow.addArrangedSubview(pageInParaField)
        manualRow.addArrangedSubview(jumpManualBtn)
        mainStack.addArrangedSubview(manualRow)

        let gridTitle = NSTextField(labelWithString: L.orClickPage)
        gridTitle.font = UIFont.of(11)
        gridTitle.textColor = .secondaryLabelColor
        mainStack.addArrangedSubview(gridTitle)

        pageGridStack.orientation = .vertical
        pageGridStack.alignment = .leading
        pageGridStack.spacing = 8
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

            mainStack.topAnchor.constraint(equalTo: doc.topAnchor, constant: 16),
            mainStack.leadingAnchor.constraint(equalTo: doc.leadingAnchor, constant: 10),
            mainStack.trailingAnchor.constraint(equalTo: doc.trailingAnchor, constant: -10),
            mainStack.bottomAnchor.constraint(equalTo: doc.bottomAnchor, constant: -16)
        ])

        mainStack.setCustomSpacing(16, after: quickPreviewLabel)
        mainStack.setCustomSpacing(16, after: sep)
        mainStack.setCustomSpacing(16, after: manualRow)

        rebuildPageGrid()
    }

    @objc private func quickTextDidChange() {
        let text = quickJumpField.stringValue
        if let parsed = QuranData.parseQuickJump(text) {
            quickPreviewLabel.textColor = .labelColor
            switch parsed {
            case let .paraPage(para, pageInPara, pdfPage):
                let surah = QuranData.surah(forPDFPage: pdfPage)?.title ?? ""
                quickPreviewLabel.stringValue = "\(L.para(para.id)), \(L.page(pageInPara, of: para.pageCount)) (\(surah) • \(L.mushafPage(pdfPage)))"
            case let .directPage(pdfPage):
                let surah = QuranData.surah(forPDFPage: pdfPage)?.title ?? ""
                quickPreviewLabel.stringValue = "\(L.mushafPage(pdfPage)) (\(surah))"
            }
        } else {
            quickPreviewLabel.textColor = .secondaryLabelColor
            quickPreviewLabel.stringValue = L.quickHint
        }
    }

    @objc private func submitQuickJump() {
        guard let parsed = QuranData.parseQuickJump(quickJumpField.stringValue) else { return }
        switch parsed {
        case let .paraPage(para, pageInPara, _):
            selectedParaId = para.id
            paraPopup.selectItem(at: para.id - 1)
            pageInParaField.stringValue = LocalNumber.format(pageInPara)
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
        let norm = LocalNumber.normalizeDigits(pageInParaField.stringValue)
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
                row.spacing = 8
                pageGridStack.addArrangedSubview(row)
                row.widthAnchor.constraint(equalTo: pageGridStack.widthAnchor).isActive = true
                rowStack = row
            }

            let btn = NSButton(title: LocalNumber.format(p), target: self, action: #selector(gridPageClicked(_:)))
            btn.tag = p
            btn.bezelStyle = .rounded
            btn.font = UIFont.of(12)
            let targetPDF = para.pdfPage(forPageInPara: p)
            if store.currentPage == targetPDF {
                btn.contentTintColor = .controlAccentColor
            }
            btn.toolTip = "\(L.para(para.id)), \(L.page(p)) (\(L.mushafPage(targetPDF)))"
            rowStack?.addArrangedSubview(btn)
        }
        // Empty places keep the buttons of a short last row as wide as the others.
        while let row = rowStack, row.arrangedSubviews.count < cols { row.addArrangedSubview(NSView()) }
        pageGridStack.applyLanguageDirection()
    }

    @objc private func gridPageClicked(_ sender: NSButton) {
        let para = QuranData.paras[max(0, min(29, selectedParaId - 1))]
        pageInParaField.stringValue = LocalNumber.format(sender.tag)
        store.goToPara(para, pageInPara: sender.tag)
    }

    // MARK: - Bookmarks Tab
    private func setupBookmarksTab() {
        configureTable(bookmarkTable, in: bookmarkScroll, tag: 3)
        contentContainer.addSubview(bookmarkScroll)

        emptyBookmarkLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyBookmarkLabel.alignment = .center
        emptyBookmarkLabel.font = UIFont.of(12)
        emptyBookmarkLabel.textColor = .secondaryLabelColor
        emptyBookmarkLabel.loosenLines()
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
        table.rowHeight = 52
        table.style = .inset // .sourceList would paint its own grey behind the list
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
                badge: LocalNumber.format(surah.id),
                title: surah.title,
                subtitle: "\(L.para(label: surah.paraLabel)) • \(L.page(surah.startPage))",
                trailingArabic: AppLanguage.current.isRightToLeft ? "" : surah.nameArabic,
                isActive: isActive
            )
        case 2:
            let para = QuranData.paras[row]
            let isActive = store.currentParaInfo?.para.id == para.id
            return makeIndexCell(
                badge: LocalNumber.format(para.id),
                title: para.fullTitle,
                subtitle: "\(L.pages(para.startPage, para.endPage)) • \(L.pageCount(para.pageCount))",
                trailingArabic: AppLanguage.current.isRightToLeft ? "" : para.nameArabic,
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

        let badgeLabel = NumberBadge(badge, isActive: isActive)

        let titleLabel = NSTextField(labelWithString: title)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = UIFont.of(13, bold: isActive)
        titleLabel.textColor = .labelColor
        titleLabel.lineBreakMode = .byTruncatingTail

        let subLabel = NSTextField(labelWithString: subtitle)
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.font = UIFont.of(11)
        subLabel.textColor = .secondaryLabelColor
        subLabel.lineBreakMode = .byTruncatingTail

        let arabicLabel = NSTextField(labelWithString: trailingArabic)
        arabicLabel.translatesAutoresizingMaskIntoConstraints = false
        arabicLabel.font = UIFont.arabic(14)
        arabicLabel.textColor = isActive ? .labelColor : .secondaryLabelColor
        arabicLabel.alignment = .natural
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
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: arabicLabel.leadingAnchor, constant: -8),
            titleLabel.topAnchor.constraint(equalTo: cell.topAnchor, constant: 8 - UIFont.extraLeading),

            subLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subLabel.trailingAnchor.constraint(lessThanOrEqualTo: arabicLabel.leadingAnchor, constant: -8),
            subLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2 + UIFont.extraLeading)
        ])
        cell.applyLanguageDirection()

        return cell
    }

    private func makeBookmarkCell(bookmark: QuranBookmark, index: Int) -> NSView {
        let cell = NSView()

        let titleLabel = NSTextField(labelWithString: bookmark.displayTitle)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.font = UIFont.of(13, bold: true)
        titleLabel.lineBreakMode = .byTruncatingTail

        let subLabel = NSTextField(labelWithString: bookmark.displaySubtitle)
        subLabel.translatesAutoresizingMaskIntoConstraints = false
        subLabel.font = UIFont.of(11)
        subLabel.textColor = .secondaryLabelColor
        subLabel.lineBreakMode = .byTruncatingTail

        let delBtn = NSButton(image: NSImage(systemSymbolName: "trash", accessibilityDescription: L.delete)!, target: self, action: #selector(removeBookmarkClicked(_:)))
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
            titleLabel.trailingAnchor.constraint(equalTo: delBtn.leadingAnchor, constant: -8),
            titleLabel.topAnchor.constraint(equalTo: cell.topAnchor, constant: 8 - UIFont.extraLeading),

            subLabel.leadingAnchor.constraint(equalTo: titleLabel.leadingAnchor),
            subLabel.trailingAnchor.constraint(equalTo: titleLabel.trailingAnchor),
            subLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 2 + UIFont.extraLeading)
        ])
        cell.applyLanguageDirection()

        return cell
    }
}
