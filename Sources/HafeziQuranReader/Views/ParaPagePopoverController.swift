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
        stack.spacing = 10
        view.addSubview(stack)

        let title = NSTextField(labelWithString: "পারা ও পৃষ্ঠা দিয়ে খুঁজুন (⌘G)")
        title.font = .systemFont(ofSize: 13, weight: .semibold)
        stack.addArrangedSubview(title)

        let quickRow = NSStackView()
        quickRow.orientation = .horizontal
        quickRow.spacing = 6
        quickField.placeholderString = "যেমন: ১২ ৫ অথবা 12:5"
        quickField.target = self
        quickField.action = #selector(submitQuick)
        NotificationCenter.default.addObserver(self, selector: #selector(quickChanged), name: NSControl.textDidChangeNotification, object: quickField)

        let goQuick = NSButton(title: "যান", target: self, action: #selector(submitQuick))
        goQuick.bezelStyle = .rounded
        goQuick.keyEquivalent = "\r"
        quickRow.addArrangedSubview(quickField)
        quickRow.addArrangedSubview(goQuick)
        stack.addArrangedSubview(quickRow)
        quickRow.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true

        previewLabel.font = .systemFont(ofSize: 11)
        previewLabel.textColor = .secondaryLabelColor
        previewLabel.stringValue = "পারা ও পৃষ্ঠা লিখুন (যেমন: ১২ ৫) অথবা সরাসরি পৃষ্ঠা।"
        stack.addArrangedSubview(previewLabel)

        let sep = NSBox()
        sep.boxType = .separator
        stack.addArrangedSubview(sep)
        sep.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true

        let pickerRow = NSStackView()
        pickerRow.orientation = .horizontal
        pickerRow.spacing = 8

        for p in QuranData.paras {
            paraPopup.addItem(withTitle: "পারা \(BengaliNumber.format(p.id)) — \(p.nameBangla)")
        }
        paraPopup.target = self
        paraPopup.action = #selector(paraChanged)
        paraPopup.widthAnchor.constraint(equalToConstant: 195).isActive = true

        pageField.placeholderString = "পৃষ্ঠা"
        pageField.alignment = .center
        pageField.target = self
        pageField.action = #selector(submitPicker)
        pageField.widthAnchor.constraint(equalToConstant: 60).isActive = true

        pickerRow.addArrangedSubview(paraPopup)
        pickerRow.addArrangedSubview(pageField)
        stack.addArrangedSubview(pickerRow)

        maxPageLabel.font = .systemFont(ofSize: 11)
        maxPageLabel.textColor = .secondaryLabelColor
        stack.addArrangedSubview(maxPageLabel)

        let jumpBtn = NSButton(title: "নির্দিষ্ট পৃষ্ঠায় যান", target: self, action: #selector(submitPicker))
        jumpBtn.bezelStyle = .rounded
        stack.addArrangedSubview(jumpBtn)
        jumpBtn.widthAnchor.constraint(equalTo: stack.widthAnchor).isActive = true

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.topAnchor, constant: 14),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -14),
            stack.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -14)
        ])

        syncWithCurrent()
    }

    override func viewDidAppear() {
        super.viewDidAppear()
        syncWithCurrent()
        view.window?.makeFirstResponder(quickField)
    }

    private func syncWithCurrent() {
        if let info = store.currentParaInfo {
            paraPopup.selectItem(at: info.para.id - 1)
            pageField.stringValue = String(info.pageInPara)
        } else {
            paraPopup.selectItem(at: 0)
            pageField.stringValue = "1"
        }
        updateMaxLabel()
    }

    @objc private func paraChanged() {
        updateMaxLabel()
    }

    private func updateMaxLabel() {
        let para = QuranData.paras[max(0, min(29, paraPopup.indexOfSelectedItem))]
        maxPageLabel.stringValue = "এই পারায় মোট \(BengaliNumber.format(para.pageCount)) পৃষ্ঠা (মূল পৃষ্ঠা \(BengaliNumber.format(para.startPage))–\(BengaliNumber.format(para.endPage)))"
    }

    @objc private func quickChanged() {
        if let parsed = QuranData.parseQuickJump(quickField.stringValue) {
            previewLabel.textColor = .controlAccentColor
            switch parsed {
            case let .paraPage(para, pageInPara, pdfPage):
                let surah = QuranData.surah(forPDFPage: pdfPage)?.nameBangla ?? ""
                previewLabel.stringValue = "→ পারা \(BengaliNumber.format(para.id)), পৃষ্ঠা \(BengaliNumber.format(pageInPara))/\(BengaliNumber.format(para.pageCount)) • \(surah)"
            case let .directPage(pdfPage):
                let surah = QuranData.surah(forPDFPage: pdfPage)?.nameBangla ?? ""
                previewLabel.stringValue = "→ মূল পৃষ্ঠা \(BengaliNumber.format(pdfPage)) • \(surah)"
            }
        } else {
            previewLabel.textColor = .secondaryLabelColor
            previewLabel.stringValue = "পারা ও পৃষ্ঠা লিখুন (যেমন: ১২ ৫) অথবা সরাসরি পৃষ্ঠা।"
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
        let norm = BengaliNumber.normalizeDigits(pageField.stringValue)
        let pageNum = Int(norm.trimmingCharacters(in: .whitespaces)) ?? 1
        store.goToPara(para, pageInPara: pageNum)
        onDismiss?()
    }
}
