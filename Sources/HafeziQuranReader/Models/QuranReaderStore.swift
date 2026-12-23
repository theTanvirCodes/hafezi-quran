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
        case .paper: return "ক্রীম পেপার"
        case .crispWhite: return "সাদা"
        case .night: return "রাতের মোড"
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

    var pageBackgroundColor: NSColor {
        switch self {
        case .paper: return NSColor(calibratedRed: 0.985, green: 0.965, blue: 0.915, alpha: 1.0)
        case .crispWhite: return .white
        case .night: return NSColor(calibratedRed: 0.12, green: 0.13, blue: 0.15, alpha: 1.0)
        }
    }
}

struct QuranBookmark: Codable, Equatable {
    let id: UUID
    let pdfPage: Int
    let title: String
    let subtitle: String
    let createdAt: Date
}

extension Notification.Name {
    static let quranStateDidChange = Notification.Name("QuranReaderStateDidChange")
    static let quranBookmarksDidChange = Notification.Name("QuranReaderBookmarksDidChange")
}

final class QuranReaderStore {
    static let shared = QuranReaderStore()

    private(set) var pdfDocument: PDFDocument?
    private(set) var loadError: String?

    private(set) var currentPage: Int = 2
    private(set) var highlightedPage: Int?
    private(set) var twoPageMode: Bool = true
    private(set) var theme: ReadingTheme = .paper
    private(set) var zoomScale: CGFloat = 1.0
    private(set) var bookmarks: [QuranBookmark] = []

    private let imageCache = NSCache<NSString, NSImage>()
    private let renderQueue = DispatchQueue(label: "com.islambangla.quran.render", qos: .userInitiated, attributes: .concurrent)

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
        imageCache.countLimit = 48
        loadBookmarks()
        loadBundledPDF()
    }

    func loadBundledPDF() {
        let candidates: [URL] = [
            Bundle.main.url(forResource: "HafeziQuran", withExtension: "pdf"),
            Bundle.main.resourceURL?.appendingPathComponent("HafeziQuran.pdf"),
            URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
                .appendingPathComponent("Resources/HafeziQuran.pdf")
        ].compactMap { $0 }

        for url in candidates {
            if FileManager.default.fileExists(atPath: url.path),
               let doc = PDFDocument(url: url) {
                self.pdfDocument = doc
                self.loadError = nil
                notifyStateChanged()
                return
            }
        }
        self.loadError = "কুরআন শরীফের পিডিএফ ফাইল পাওয়া যায়নি।"
        notifyStateChanged()
    }

    func openCustomPDF() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.pdf]
        panel.allowsMultipleSelection = false
        panel.title = "কুরআন শরীফের পিডিএফ নির্বাচন করুন"
        if panel.runModal() == .OK, let url = panel.url, let doc = PDFDocument(url: url) {
            imageCache.removeAllObjects()
            self.pdfDocument = doc
            self.loadError = nil
            self.currentPage = min(2, doc.pageCount)
            notifyStateChanged()
        }
    }

    func goToPage(_ page: Int, highlight: Bool = true) {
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

        notifyStateChanged()
    }

    func goToSurah(_ surah: SurahInfo) {
        goToPage(surah.startPage, highlight: true)
    }

    func goToPara(_ para: ParaInfo, pageInPara: Int = 1) {
        goToPage(para.pdfPage(forPageInPara: pageInPara), highlight: true)
    }

    /// RTL forward: advance to next spread (higher page numbers, to the left)
    func nextSpread() {
        if twoPageMode {
            let spread = currentSpread
            if let left = spread.leftPage {
                let next = min(totalPages, left + 1)
                if next != currentPage { goToPage(next, highlight: false) }
            } else if let right = spread.rightPage {
                let next = min(totalPages, right + 2)
                if next != currentPage { goToPage(next, highlight: false) }
            }
        } else if currentPage < totalPages {
            goToPage(currentPage + 1, highlight: false)
        }
    }

    /// RTL backward: return to previous spread (lower page numbers, to the right)
    func previousSpread() {
        if twoPageMode {
            let spread = currentSpread
            if let right = spread.rightPage {
                let prev = max(1, right - 2)
                if prev != currentPage { goToPage(prev, highlight: false) }
            } else if let left = spread.leftPage, left > 1 {
                goToPage(max(1, left - 2), highlight: false)
            }
        } else if currentPage > 1 {
            goToPage(currentPage - 1, highlight: false)
        }
    }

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
        imageCache.removeAllObjects()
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
            let title = currentSurah?.nameBangla ?? "পৃষ্ঠা \(BengaliNumber.format(currentPage))"
            let subtitle: String
            if let info = currentParaInfo {
                subtitle = "পারা \(BengaliNumber.format(info.para.id)) • পৃষ্ঠা \(BengaliNumber.format(info.pageInPara))/\(BengaliNumber.format(info.para.pageCount)) (মূল পৃষ্ঠা \(BengaliNumber.format(currentPage)))"
            } else {
                subtitle = "মূল পৃষ্ঠা \(BengaliNumber.format(currentPage))"
            }
            let bm = QuranBookmark(id: UUID(), pdfPage: currentPage, title: title, subtitle: subtitle, createdAt: Date())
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

    /// Renders a PDF page at crisp 3x Retina resolution and applies the active reading theme (Paper / White / Night).
    func renderPage(_ pageNumber: Int, theme: ReadingTheme, completion: @escaping (NSImage?) -> Void) {
        let key = "\(pageNumber)-\(theme.rawValue)" as NSString
        if let cached = imageCache.object(forKey: key) {
            completion(cached)
            return
        }

        guard let doc = pdfDocument, pageNumber >= 1, pageNumber <= doc.pageCount else {
            completion(nil)
            return
        }

        renderQueue.async { [weak self] in
            guard let page = doc.page(at: pageNumber - 1) else {
                DispatchQueue.main.async { completion(nil) }
                return
            }

            let bounds = page.bounds(for: .mediaBox)
            let scale: CGFloat = 3.0
            let width = Int(bounds.width * scale)
            let height = Int(bounds.height * scale)

            guard let colorSpace = CGColorSpace(name: CGColorSpace.sRGB),
                  let ctx = CGContext(
                    data: nil,
                    width: width,
                    height: height,
                    bitsPerComponent: 8,
                    bytesPerRow: width * 4,
                    space: colorSpace,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                  ) else {
                DispatchQueue.main.async { completion(nil) }
                return
            }

            ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
            ctx.fill(CGRect(x: 0, y: 0, width: width, height: height))
            ctx.interpolationQuality = .high
            ctx.scaleBy(x: scale, y: scale)
            page.draw(with: .mediaBox, to: ctx)

            // Apply theme tint directly on the pixel buffer for crisp, artifact-free paper/night rendering
            if let data = ctx.data {
                let ptr = data.bindMemory(to: UInt8.self, capacity: width * height * 4)
                let count = width * height
                switch theme {
                case .crispWhite:
                    break
                case .paper:
                    // Multiply onto warm cream paper (251, 246, 233)
                    for i in 0..<count {
                        let o = i * 4
                        ptr[o]     = UInt8((Int(ptr[o])     * 251) / 255)
                        ptr[o + 1] = UInt8((Int(ptr[o + 1]) * 246) / 255)
                        ptr[o + 2] = UInt8((Int(ptr[o + 2]) * 233) / 255)
                    }
                case .night:
                    // Soft inverted ivory calligraphy on deep slate (30, 33, 38) -> (232, 226, 214)
                    for i in 0..<count {
                        let o = i * 4
                        let lum = (Int(ptr[o]) * 77 + Int(ptr[o + 1]) * 150 + Int(ptr[o + 2]) * 29) >> 8
                        let inv = 255 - lum
                        ptr[o]     = UInt8(30 + (inv * 202) / 255)
                        ptr[o + 1] = UInt8(33 + (inv * 193) / 255)
                        ptr[o + 2] = UInt8(38 + (inv * 176) / 255)
                    }
                }
            }

            guard let cgImage = ctx.makeImage() else {
                DispatchQueue.main.async { completion(nil) }
                return
            }

            let image = NSImage(cgImage: cgImage, size: NSSize(width: bounds.width, height: bounds.height))
            self?.imageCache.setObject(image, forKey: key)
            DispatchQueue.main.async { completion(image) }
        }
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
