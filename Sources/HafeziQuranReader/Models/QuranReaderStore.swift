import Foundation
import AppKit
import PDFKit
import UniformTypeIdentifiers

enum ReadingTheme: String, CaseIterable {
    case paper = "paper"
    case crispWhite = "white"
    case night = "night"

    var label: String {
        switch self {
        case .paper: return L.themePaper
        case .crispWhite: return L.themeWhite
        case .night: return L.themeNight
        }
    }

    var symbolName: String {
        switch self {
        case .paper: return "book.pages"
        case .crispWhite: return "sun.max"
        case .night: return "moon.stars"
        }
    }

    var canvasColor: NSColor {
        switch self {
        case .paper: return NSColor(calibratedRed: 0.90, green: 0.87, blue: 0.80, alpha: 1.0)
        case .crispWhite: return NSColor(calibratedRed: 0.92, green: 0.92, blue: 0.93, alpha: 1.0)
        case .night: return NSColor(calibratedRed: 0.09, green: 0.10, blue: 0.11, alpha: 1.0)
        }
    }

    /// sRGB values, 0...255.
    var inkAndPaper: (ink: [Double], paper: [Double]) {
        switch self {
        case .paper: return ([0, 0, 0], [251, 246, 233])
        case .crispWhite: return ([0, 0, 0], [255, 255, 255])
        case .night: return ([232, 226, 214], [30, 33, 38])
        }
    }

    var pageBackgroundColor: NSColor {
        let paper = inkAndPaper.paper
        return NSColor(srgbRed: paper[0] / 255, green: paper[1] / 255, blue: paper[2] / 255, alpha: 1)
    }
}

struct QuranBookmark: Codable, Equatable {
    let id: UUID
    let pdfPage: Int
    let title: String
    let subtitle: String
    let createdAt: Date

    /// Shown in the current language, whatever language it was saved in.
    var displayTitle: String { QuranData.surah(forPDFPage: pdfPage)?.title ?? L.page(pdfPage) }
    var displaySubtitle: String { Self.subtitle(forPage: pdfPage) }

    static func subtitle(forPage page: Int) -> String {
        guard let info = QuranData.pageWithinPara(forPDFPage: page) else { return L.mushafPage(page) }
        return "\(L.para(info.para.id)) • \(L.page(info.pageInPara, of: info.para.pageCount)) (\(L.mushafPage(page)))"
    }
}

extension Notification.Name {
    static let quranStateDidChange = Notification.Name("QuranReaderStateDidChange")
    static let quranBookmarksDidChange = Notification.Name("QuranReaderBookmarksDidChange")
}

enum TurnDirection {
    case forward, backward
}

final class QuranReaderStore {
    static let shared = QuranReaderStore()

    private(set) var pdfDocument: PDFDocument?

    private(set) var currentPage: Int = 2
    private(set) var highlightedPage: Int?
    private(set) var twoPageMode: Bool = true
    private(set) var theme: ReadingTheme = .paper
    private(set) var zoomScale: CGFloat = 1.0
    private(set) var bookmarks: [QuranBookmark] = []

    /// Set only while a page turn is being announced, so the view knows to animate it.
    private(set) var turnDirection: TurnDirection?

    private final class CachedScan {
        let page: PageRenderer.GrayPage
        init(_ page: PageRenderer.GrayPage) { self.page = page }
    }

    private let imageCache = NSCache<NSString, CGImage>()
    private let scanCache = NSCache<NSNumber, CachedScan>()
    private let renderQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1 // PDFKit pages are not safe to draw in parallel
        queue.qualityOfService = .userInitiated
        return queue
    }()

    var totalPages: Int {
        pdfDocument?.pageCount ?? QuranData.totalPDFPages
    }

    var currentSpread: (rightPage: Int?, leftPage: Int?) {
        QuranData.spread(containing: currentPage, totalPages: totalPages)
    }

    var currentParaInfo: (para: ParaInfo, pageInPara: Int)? {
        QuranData.pageWithinPara(forPDFPage: currentPage)
    }

    var currentSurah: SurahInfo? {
        QuranData.surah(forPDFPage: currentPage)
    }

    var isCurrentPageBookmarked: Bool {
        bookmarks.contains { $0.pdfPage == currentPage }
    }

    private init() {
        let savedPage = UserDefaults.standard.integer(forKey: "lastReadPage")
        if savedPage >= 1 && savedPage <= QuranData.totalPDFPages {
            currentPage = savedPage
        }
        if UserDefaults.standard.object(forKey: "twoPageMode") != nil {
            twoPageMode = UserDefaults.standard.bool(forKey: "twoPageMode")
        }
        if let raw = UserDefaults.standard.string(forKey: "readingTheme"),
           let t = ReadingTheme(rawValue: raw) {
            theme = t
        }
        imageCache.countLimit = 16
        scanCache.countLimit = 12
        loadBookmarks()
        pdfDocument = PageRenderer.openDocument(at: Self.bundledPDF ?? Self.savedPDF)
    }

    // MARK: - The PDF

    /// The mushaf that comes with the app. Missing only when the app was built without it, because
    /// the PDF is not in the source repository.
    private static let bundledPDF = Bundle.main.url(forResource: "HafeziQuran", withExtension: "pdf")

    /// For an app built without the mushaf: its own copy of the PDF the reader chose, so the choice
    /// lasts even when the original file is moved or deleted.
    private static let savedPDF = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        .appendingPathComponent(Bundle.main.bundleIdentifier ?? "HafeziQuranReader")
        .appendingPathComponent("HafeziQuran.pdf")

    enum PDFProblem {
        case unreadable
        /// Not the 614-page print that the surah and para lists were made for.
        case otherEdition(pages: Int)
        /// Open now, but the copy failed, so it has to be chosen again next time.
        case notSaved(Error)
    }

    func choosePDF() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = false
        panel.message = L.choosePDF
        guard panel.runModal() == .OK, let url = panel.url else { return }
        report(openPDF(at: url), url: url)
    }

    private func report(_ problem: PDFProblem?, url: URL) {
        let alert = NSAlert()
        switch problem {
        case nil:
            return
        case .unreadable:
            alert.messageText = L.pdfUnreadable
        case .notSaved(let error):
            alert.messageText = L.pdfNotSaved
            alert.informativeText = error.localizedDescription
        case .otherEdition(let pages):
            alert.messageText = L.otherEdition(pages)
            alert.informativeText = L.otherEditionDetail
            alert.addButton(withTitle: L.cancel)
            alert.addButton(withTitle: L.openAnyway)
            if alert.runModal() == .alertSecondButtonReturn { report(openPDF(at: url, anyEdition: true), url: url) }
            return
        }
        alert.runModal()
    }

    /// Opens a PDF. With the mushaf in the app this lasts until it quits; without, a copy is kept.
    func openPDF(at url: URL, anyEdition: Bool = false) -> PDFProblem? {
        guard let chosen = PageRenderer.openDocument(at: url), !chosen.isLocked, chosen.pageCount > 0 else { return .unreadable }
        guard anyEdition || chosen.pageCount == QuranData.totalPDFPages else { return .otherEdition(pages: chosen.pageCount) }

        var problem: PDFProblem?
        if Self.bundledPDF == nil {
            do { try Self.saveCopy(of: url) } catch { problem = .notSaved(error) }
        }

        renderQueue.cancelAllOperations()
        renderQueue.waitUntilAllOperationsAreFinished()
        imageCache.removeAllObjects()
        scanCache.removeAllObjects()
        pdfDocument = chosen
        goToPage(currentPage, highlight: false)
        return problem
    }

    private static func saveCopy(of url: URL) throws {
        let files = FileManager.default
        guard url.resolvingSymlinksInPath() != savedPDF.resolvingSymlinksInPath() else { return }
        try files.createDirectory(at: savedPDF.deletingLastPathComponent(), withIntermediateDirectories: true)
        // Copied beside the old file first, so a failed copy never costs the reader the PDF they had.
        let incoming = savedPDF.appendingPathExtension("new")
        try? files.removeItem(at: incoming)
        try files.copyItem(at: url, to: incoming)
        _ = try files.replaceItemAt(savedPDF, withItemAt: incoming)
    }

    func goToPage(_ page: Int, highlight: Bool = true, turn: TurnDirection? = nil) {
        let clamped = max(1, min(totalPages, page))
        currentPage = clamped
        UserDefaults.standard.set(currentPage, forKey: "lastReadPage")

        if highlight {
            highlightedPage = clamped
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.3) { [weak self] in
                guard let self, self.highlightedPage == clamped else { return }
                self.highlightedPage = nil
                self.notifyStateChanged()
            }
        } else {
            highlightedPage = nil
        }

        turnDirection = turn
        notifyStateChanged()
        turnDirection = nil
    }

    func goToSurah(_ surah: SurahInfo) {
        goToPage(surah.startPage, highlight: true)
    }

    func goToPara(_ para: ParaInfo, pageInPara: Int = 1) {
        goToPage(para.pdfPage(forPageInPara: pageInPara), highlight: true)
    }

    /// Page to go to when turning one leaf, or nil at either end. RTL: forward means higher page
    /// numbers, to the left.
    func turnTarget(forward: Bool) -> Int? {
        var target = currentPage
        if !twoPageMode {
            target += forward ? 1 : -1
        } else {
            let spread = currentSpread
            if forward {
                target = spread.leftPage.map { $0 + 1 } ?? spread.rightPage.map { $0 + 2 } ?? target
            } else {
                target = spread.rightPage.map { $0 - 2 } ?? spread.leftPage.map { $0 - 2 } ?? target
            }
        }
        target = max(1, min(totalPages, target))
        return target == currentPage ? nil : target
    }

    func turnPage(forward: Bool, animated: Bool = true) {
        guard let target = turnTarget(forward: forward) else { return }
        goToPage(target, highlight: false, turn: animated ? (forward ? .forward : .backward) : nil)
    }

    func nextSpread(animated: Bool = true) { turnPage(forward: true, animated: animated) }
    func previousSpread(animated: Bool = true) { turnPage(forward: false, animated: animated) }

    func setTwoPageMode(_ enabled: Bool) {
        twoPageMode = enabled
        UserDefaults.standard.set(enabled, forKey: "twoPageMode")
        notifyStateChanged()
    }

    func toggleTwoPageMode() {
        setTwoPageMode(!twoPageMode)
    }

    func setTheme(_ newTheme: ReadingTheme) {
        guard theme != newTheme else { return }
        theme = newTheme
        UserDefaults.standard.set(newTheme.rawValue, forKey: "readingTheme")
        notifyStateChanged()
    }

    func setZoom(_ scale: CGFloat) {
        zoomScale = max(0.7, min(2.5, scale))
        notifyStateChanged()
    }

    func zoomIn() { setZoom(zoomScale + 0.15) }
    func zoomOut() { setZoom(zoomScale - 0.15) }
    func resetZoom() { setZoom(1.0) }

    func toggleBookmark() {
        if let idx = bookmarks.firstIndex(where: { $0.pdfPage == currentPage }) {
            bookmarks.remove(at: idx)
        } else {
            let bm = QuranBookmark(
                id: UUID(), pdfPage: currentPage, title: currentSurah?.title ?? L.page(currentPage),
                subtitle: QuranBookmark.subtitle(forPage: currentPage), createdAt: Date()
            )
            bookmarks.insert(bm, at: 0)
        }
        saveBookmarks()
        NotificationCenter.default.post(name: .quranBookmarksDidChange, object: self)
        notifyStateChanged()
    }

    func removeBookmark(_ bookmark: QuranBookmark) {
        bookmarks.removeAll { $0.id == bookmark.id }
        saveBookmarks()
        NotificationCenter.default.post(name: .quranBookmarksDidChange, object: self)
        notifyStateChanged()
    }

    // MARK: - Page images

    /// Already rendered image, if there is one.
    func cachedImage(_ page: Int, theme: ReadingTheme, pixelSize: CGSize) -> CGImage? {
        imageCache.object(forKey: imageKey(page, theme, pixelSize))
    }

    /// Renders the pages on show, then the ones a page turn would need next.
    /// A newer call drops whatever an older one has not started, so dragging the slider stays light.
    func renderPages(_ pages: [Int], thenPrepare nearby: [Int], theme: ReadingTheme, pixelSize: CGSize, completion: @escaping () -> Void) {
        renderQueue.cancelAllOperations()
        let visible = BlockOperation()
        visible.addExecutionBlock { [weak self, unowned visible] in
            for page in pages where !visible.isCancelled { self?.renderIntoCache(page, theme: theme, pixelSize: pixelSize) }
            if !visible.isCancelled { DispatchQueue.main.async(execute: completion) }
        }
        renderQueue.addOperation(visible)
        for page in nearby {
            renderQueue.addOperation { [weak self] in self?.renderIntoCache(page, theme: theme, pixelSize: pixelSize) }
        }
    }

    private func renderIntoCache(_ page: Int, theme: ReadingTheme, pixelSize: CGSize) {
        let key = imageKey(page, theme, pixelSize)
        guard imageCache.object(forKey: key) == nil,
              let document = pdfDocument, page >= 1, page <= document.pageCount else { return }
        let scanKey = NSNumber(value: page)
        var smooth = scanCache.object(forKey: scanKey)?.page
        if smooth == nil, let pdfPage = document.page(at: page - 1) {
            smooth = PageRenderer.scan(of: pdfPage).flatMap(PageRenderer.smoothed)
            if let smooth { scanCache.setObject(CachedScan(smooth), forKey: scanKey) }
        }
        if let smooth, let image = PageRenderer.display(smooth, theme: theme, pixelSize: pixelSize) {
            imageCache.setObject(image, forKey: key)
        }
    }

    private func imageKey(_ page: Int, _ theme: ReadingTheme, _ size: CGSize) -> NSString {
        "\(page)-\(theme.rawValue)-\(Int(size.width))x\(Int(size.height))" as NSString
    }

    private func notifyStateChanged() {
        NotificationCenter.default.post(name: .quranStateDidChange, object: self)
    }

    private func loadBookmarks() {
        guard let data = UserDefaults.standard.data(forKey: "quranBookmarks"),
              let decoded = try? JSONDecoder().decode([QuranBookmark].self, from: data) else {
            return
        }
        bookmarks = decoded
    }

    private func saveBookmarks() {
        if let encoded = try? JSONEncoder().encode(bookmarks) {
            UserDefaults.standard.set(encoded, forKey: "quranBookmarks")
        }
    }
}
