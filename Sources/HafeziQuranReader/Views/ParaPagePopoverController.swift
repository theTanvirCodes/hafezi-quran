import AppKit

final class ParaPagePopoverController: NSViewController {
    private let store = QuranReaderStore.shared
    var onDismiss: (() -> Void)?

    private let quickField = NSTextField()
    private let previewLabel = NSTextField(wrappingLabelWithString: "")
    private let paraPopup = NSPopUpButton()
    private let pageField = NSTextField()
    private let maxPageLabel = NSTextField(labelWithString: "")

    override func loadView() {
        self.view = NSView(frame: NSRect(x: 0, y: 0, width: 320, height: 220))
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        let stack = NSStackView()
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.orientation = .vertical
        stack.alignment = .leading
        stack.spacing = 8 // inside a group; the groups are set apart below
        view.addSubview(stack)

        let title = NSTextField(labelWithString: L.findByParaPage + " (⌘G)")
        title.font = UIFont.of(13, bold: true)
        stack.addArrangedSubview(title)

        let quickRow = NSStackView()
        quickRow.orientation = .horizontal
        quickRow.spacing = 8
        quickField.font = UIFont.of(12)
        quickField.placeholderString = L.quickPlaceholder
        quickField.target = self
        quickField.action = #selector(submitQuick)
        NotificationCenter.default.addObserver(self, selector: #selector(quickChanged), name: NSControl.textDidChangeNotification, object: quickField)

        let goQuick = NSButton(title: L.go, target: self, action: #selector(submitQuick))
        goQuick.bezelStyle = .rounded
        goQuick.font = UIFont.of(12)
        goQuick.keyEquivalent = "\r"
        quickRow.addArrangedSubview(quickField)
        quickRow.addArrangedSubview(goQuick)
        stack.addArrangedSubview(quickRow)
        quickRow.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true

        previewLabel.font = UIFont.of(11)
        previewLabel.textColor = .secondaryLabelColor
        previewLabel.stringValue = L.quickHint
        stack.addArrangedSubview(previewLabel)

        let sep = NSBox()
        sep.boxType = .separator
        stack.addArrangedSubview(sep)
        sep.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true

        let pickerRow = NSStackView()
        pickerRow.orientation = .horizontal
        pickerRow.spacing = 8

        paraPopup.font = UIFont.of(12)
        paraPopup.menu?.font = UIFont.of(12)
        for p in QuranData.paras {
            paraPopup.addItem(withTitle: p.fullTitle)
        }
        paraPopup.target = self
        paraPopup.action = #selector(paraChanged)
        paraPopup.widthAnchor.constraint(equalToConstant: 195).isActive = true

        pageField.font = UIFont.of(12)
        pageField.placeholderString = L.page
        pageField.alignment = .center
        pageField.target = self
        pageField.action = #selector(submitPicker)
        pageField.widthAnchor.constraint(equalToConstant: 60).isActive = true

        pickerRow.addArrangedSubview(paraPopup)
        pickerRow.addArrangedSubview(pageField)
        stack.addArrangedSubview(pickerRow)

        maxPageLabel.font = UIFont.of(11)
        maxPageLabel.textColor = .secondaryLabelColor
        stack.addArrangedSubview(maxPageLabel)

        let jumpBtn = NSButton(title: L.goToThisPage, target: self, action: #selector(submitPicker))
        jumpBtn.bezelStyle = .rounded
        jumpBtn.font = UIFont.of(12)
        stack.addArrangedSubview(jumpBtn)
        jumpBtn.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true

        stack.setCustomSpacing(12, after: title)
        [previewLabel, sep, maxPageLabel].forEach { stack.setCustomSpacing(16, after: $0) }

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -16)
        ])

        syncWithCurrent()
        view.applyLanguageDirection()
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        syncWithCurrent()
        view.window?.makeFirstResponder(quickField)
    }

    private func syncWithCurrent() {
        if let info = store.currentParaInfo {
            paraPopup.selectItem(at: info.para.id - 1)
            pageField.stringValue = LocalNumber.format(info.pageInPara)
        } else {
            paraPopup.selectItem(at: 0)
            pageField.stringValue = LocalNumber.format(1)
        }
        updateMaxLabel()
    }

    @objc private func paraChanged() {
        updateMaxLabel()
    }

    private func updateMaxLabel() {
        let para = QuranData.paras[max(0, min(29, paraPopup.indexOfSelectedItem))]
        maxPageLabel.stringValue = L.paraTotal(para)
    }

    @objc private func quickChanged() {
        if let parsed = QuranData.parseQuickJump(quickField.stringValue) {
            previewLabel.textColor = .labelColor
            switch parsed {
            case let .paraPage(para, pageInPara, pdfPage):
                let surah = QuranData.surah(forPDFPage: pdfPage)?.title ?? ""
                previewLabel.stringValue = "\(L.para(para.id)), \(L.page(pageInPara, of: para.pageCount)) • \(surah)"
            case let .directPage(pdfPage):
                let surah = QuranData.surah(forPDFPage: pdfPage)?.title ?? ""
                previewLabel.stringValue = "\(L.mushafPage(pdfPage)) • \(surah)"
            }
        } else {
            previewLabel.textColor = .secondaryLabelColor
            previewLabel.stringValue = L.quickHint
        }
    }

    @objc private func submitQuick() {
        guard let parsed = QuranData.parseQuickJump(quickField.stringValue) else { return }
        switch parsed {
        case let .paraPage(para, pageInPara, _):
            store.goToPara(para, pageInPara: pageInPara)
        case let .directPage(pdfPage):
            store.goToPage(pdfPage, highlight: true)
        }
        quickField.stringValue = ""
        onDismiss?()
    }

    @objc private func submitPicker() {
        let para = QuranData.paras[max(0, min(29, paraPopup.indexOfSelectedItem))]
        let norm = LocalNumber.normalizeDigits(pageField.stringValue)
        let pageNum = Int(norm.trimmingCharacters(in: .whitespaces)) ?? 1
        store.goToPara(para, pageInPara: pageNum)
        onDismiss?()
    }
}
