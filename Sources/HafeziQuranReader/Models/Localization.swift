import Foundation

extension Notification.Name {
    static let appLanguageDidChange = Notification.Name("AppLanguageDidChange")
}

enum AppLanguage: String, CaseIterable {
    case bangla = "bn"
    case english = "en"
    case arabic = "ar"
    case urdu = "ur"

    var nativeName: String {
        switch self {
        case .bangla: return "বাংলা"
        case .english: return "English"
        case .arabic: return "العربية"
        case .urdu: return "اردو"
        }
    }

    var isRightToLeft: Bool { self == .arabic || self == .urdu }

    fileprivate var digits: [Character] {
        switch self {
        case .bangla: return Array("০১২৩৪৫৬৭৮৯")
        case .english: return Array("0123456789")
        case .arabic: return Array("٠١٢٣٤٥٦٧٨٩")
        case .urdu: return Array("۰۱۲۳۴۵۶۷۸۹")
        }
    }

    private static let key = "appLanguage"

    static var current: AppLanguage = UserDefaults.standard.string(forKey: key).flatMap(AppLanguage.init) ?? .bangla {
        didSet {
            guard current != oldValue else { return }
            UserDefaults.standard.set(current.rawValue, forKey: key)
            NotificationCenter.default.post(name: .appLanguageDidChange, object: nil)
        }
    }
}

/// Numbers in the digits of the chosen language; reads digits of any of them.
enum LocalNumber {
    static func format(_ number: Int) -> String { localizeDigits(String(number)) }

    static func localizeDigits(_ text: String) -> String {
        let digits = AppLanguage.current.digits
        return String(normalizeDigits(text).map { char in
            char.isASCII ? (char.wholeNumberValue.map { digits[$0] } ?? char) : char
        })
    }

    /// Digits of every supported language to 0-9.
    static func normalizeDigits(_ text: String) -> String {
        String(text.map { char in
            guard let value = char.wholeNumberValue, (0...9).contains(value) else { return char }
            return Character(String(value))
        })
    }
}

/// Every text of the interface. Adding a language means one more argument in `pick`,
/// so the compiler points out each text that still needs translating.
enum L {
    private static func pick(_ bn: String, _ en: String, _ ar: String, _ ur: String) -> String {
        switch AppLanguage.current {
        case .bangla: return bn
        case .english: return en
        case .arabic: return ar
        case .urdu: return ur
        }
    }

    private static func n(_ number: Int) -> String { LocalNumber.format(number) }

    // App
    static var appTitle: String { pick("হাফেজী কুরআন শরীফ", "Hafezi Quran", "المصحف الحافظي", "حافظی قرآن مجید") }
    static var about: String { pick("হাফেজী কুরআন সম্পর্কে", "About Hafezi Quran", "حول المصحف الحافظي", "حافظی قرآن کے بارے میں") }
    static var openPDF: String { pick("অন্য পিডিএফ খুলুন...", "Open Another PDF...", "فتح ملف PDF آخر...", "دوسری PDF کھولیں...") }
    static var choosePDF: String { pick("কুরআন শরীফের পিডিএফ নির্বাচন করুন", "Choose a Quran PDF", "اختر ملف PDF للمصحف", "قرآن مجید کی PDF منتخب کریں") }
    static var welcome: String { pick(
        "এই অ্যাপের সঙ্গে কুরআনের PDF দেওয়া নেই। এমদাদিয়া লাইব্রেরির ছাপা ৬১৪ পৃষ্ঠার হাফেজী কুরআনের PDF একবার বেছে নিন। অ্যাপ নিজের কাছে একটা কপি রেখে দেবে, তাই পরে আর বাছতে হবে না।",
        "The Quran PDF does not come with this app. Choose a PDF of the 614-page Hafezi Quran printed by Emdadia Library once. The app keeps its own copy, so you will not be asked again.",
        "لا يأتي ملف المصحف مع هذا التطبيق. اختر مرة واحدة ملف PDF للمصحف الحافظي المطبوع في مكتبة إمدادية (٦١٤ صفحة). يحتفظ التطبيق بنسخة منه فلا تحتاج إلى اختياره مجددًا.",
        "اس ایپ کے ساتھ قرآن مجید کی PDF شامل نہیں۔ امدادیہ لائبریری کے ۶۱۴ صفحات والے حافظی قرآن کی PDF ایک بار منتخب کریں۔ ایپ اپنی کاپی رکھ لے گی، اس لیے دوبارہ منتخب نہیں کرنا پڑے گا۔") }
    static var pdfUnreadable: String { pick("এই PDF খোলা যাচ্ছে না।", "This PDF cannot be opened.", "تعذّر فتح ملف PDF هذا.", "یہ PDF نہیں کھل سکی۔") }
    static var pdfNotSaved: String { pick("PDF খোলা হয়েছে, কিন্তু কপি রাখা যায়নি। পরেরবার আবার বেছে নিতে হবে।", "The PDF is open, but a copy could not be saved. You will have to choose it again next time.", "فُتح الملف، لكن تعذّر حفظ نسخة منه. ستحتاج إلى اختياره مرة أخرى.", "PDF کھل گئی، مگر کاپی محفوظ نہ ہو سکی۔ اگلی بار دوبارہ منتخب کرنی ہوگی۔") }
    static func otherEdition(_ count: Int) -> String { pick("এই PDF-এ \(n(count)) পৃষ্ঠা, ৬১৪ নয়।", "This PDF has \(n(count)) pages, not 614.", "في هذا الملف \(n(count)) صفحة، وليس ٦١٤.", "اس PDF میں \(n(count)) صفحے ہیں، ۶۱۴ نہیں۔") }
    static var otherEditionDetail: String { pick("সম্ভবত এটা অন্য ছাপার কুরআন। সূরা ও পারার তালিকা এর পৃষ্ঠার সঙ্গে মিলবে না।", "It is probably another print. The surah and para lists will not match its pages.", "لعله من طبعة أخرى، فلن تطابق قوائم السور والأجزاء صفحاته.", "غالباً یہ کسی اور طباعت کا نسخہ ہے۔ سورتوں اور پاروں کی فہرست اس کے صفحات سے نہیں ملے گی۔") }
    static var openAnyway: String { pick("তবু খুলুন", "Open Anyway", "افتحه على أي حال", "پھر بھی کھولیں") }
    static var cancel: String { pick("বাতিল", "Cancel", "إلغاء", "منسوخ کریں") }
    static var fontCredits: String { pick("ফন্ট", "Fonts", "الخطوط", "فونٹس") }
    static var quit: String { pick("বন্ধ করুন", "Quit", "إنهاء", "بند کریں") }
    static var language: String { pick("ভাষা", "Language", "اللغة", "زبان") }

    // Edit menu
    static var edit: String { pick("এডিট", "Edit", "تحرير", "ترمیم") }
    static var cut: String { pick("কাট", "Cut", "قص", "کاٹیں") }
    static var copy: String { pick("কপি", "Copy", "نسخ", "کاپی کریں") }
    static var paste: String { pick("পেস্ট", "Paste", "لصق", "پیسٹ کریں") }
    static var selectAll: String { pick("সব সিলেক্ট করুন", "Select All", "تحديد الكل", "سب منتخب کریں") }

    // Navigation
    static var navigation: String { pick("নেভিগেশন", "Go", "انتقال", "جائیں") }
    static var findByParaPage: String { pick("পারা ও পৃষ্ঠা দিয়ে খুঁজুন", "Find by Para and Page", "البحث بالجزء والصفحة", "پارہ اور صفحہ سے تلاش") }
    static var findSurah: String { pick("সূরা খুঁজুন", "Find Surah", "البحث عن سورة", "سورت تلاش کریں") }
    static var surahIndex: String { pick("সূরা ইনডেক্স", "Surah Index", "فهرس السور", "سورتوں کی فہرست") }
    static var paraIndex: String { pick("পারা ইনডেক্স", "Para Index", "فهرس الأجزاء", "پاروں کی فہرست") }
    static var paraPageSearch: String { pick("পারা + পৃষ্ঠা খুঁজুন", "Para + Page Search", "بحث الجزء + الصفحة", "پارہ + صفحہ تلاش") }
    static var bookmarkList: String { pick("বুকমার্ক তালিকা", "Bookmarks", "العلامات المرجعية", "بک مارکس") }
    static var toggleBookmark: String { pick("বুকমার্ক সংরক্ষণ/মুছুন", "Add/Remove Bookmark", "إضافة/إزالة علامة", "بک مارک لگائیں/ہٹائیں") }
    static var nextPage: String { pick("পরবর্তী পৃষ্ঠা", "Next page", "الصفحة التالية", "اگلا صفحہ") }
    static var previousPage: String { pick("পূর্ববর্তী পৃষ্ঠা", "Previous page", "الصفحة السابقة", "پچھلا صفحہ") }

    // View
    static var view: String { pick("ভিউ", "View", "عرض", "منظر") }
    static var toggleSidebar: String { pick("সাইডবার দেখান/লুকান", "Show/Hide Sidebar", "إظهار/إخفاء الشريط الجانبي", "سائیڈبار دکھائیں/چھپائیں") }
    static var toggleTwoPages: String { pick("পাশাপাশি দুই পৃষ্ঠা / এক পৃষ্ঠা", "Two Pages / One Page", "صفحتان / صفحة واحدة", "دو صفحے / ایک صفحہ") }
    static var zoomIn: String { pick("বড় করুন", "Zoom In", "تكبير", "بڑا کریں") }
    static var zoomOut: String { pick("ছোট করুন", "Zoom Out", "تصغير", "چھوٹا کریں") }
    static var actualSize: String { pick("আসল সাইজ", "Actual Size", "الحجم الأصلي", "اصل سائز") }
    static var fullScreen: String { pick("ফুল স্ক্রিন", "Full Screen", "ملء الشاشة", "فل اسکرین") }
    static var theme: String { pick("থিম", "Theme", "السمة", "تھیم") }
    static var themePaper: String { pick("ক্রীম পেপার", "Cream Paper", "ورق كريمي", "کریم کاغذ") }
    static var themeWhite: String { pick("সাদা", "White", "أبيض", "سفید") }
    static var themeNight: String { pick("রাতের মোড", "Night", "ليلي", "نائٹ موڈ") }

    // Sidebar
    static var tabSurah: String { pick("সূরা", "Surah", "السور", "سورت") }
    static var tabPara: String { pick("পারা", "Para", "الأجزاء", "پارہ") }
    static var tabParaPage: String { pick("পারা + পৃষ্ঠা", "Para + Page", "الجزء + الصفحة", "پارہ + صفحہ") }
    static var tabBookmarks: String { pick("বুকমার্ক", "Marks", "العلامات", "بک مارک") }
    static var searchSurah: String { pick("সূরার নাম বা নম্বর", "Surah name or number", "اسم السورة أو رقمها", "سورت کا نام یا نمبر") }
    static var quickSearch: String { pick("দ্রুত খুঁজুন", "Quick search", "بحث سريع", "فوری تلاش") }
    static var quickPlaceholder: String { pick("যেমন: ১২ ৫ অথবা ১২:৫", "e.g. 12 5 or 12:5", "مثال: ١٢ ٥ أو ١٢:٥", "مثلاً: ۱۲ ۵ یا ۱۲:۵") }
    static var quickHint: String { pick("আগে পারা, তারপর পৃষ্ঠা। শুধু পৃষ্ঠা নম্বর দিলেও হবে।", "Para first, then page. A page number alone also works.", "الجزء أولًا ثم الصفحة. ويكفي رقم الصفحة وحده.", "پہلے پارہ، پھر صفحہ۔ صرف صفحہ نمبر بھی کافی ہے۔") }
    static var go: String { pick("যান", "Go", "انتقال", "جائیں") }
    static var choosePara: String { pick("পারা নির্বাচন করুন", "Choose a para", "اختر الجزء", "پارہ منتخب کریں") }
    static var pageNumber: String { pick("পৃষ্ঠা নম্বর", "Page number", "رقم الصفحة", "صفحہ نمبر") }
    static var goToThisPage: String { pick("এই পৃষ্ঠায় যান", "Go to page", "اذهب إلى الصفحة", "اس صفحے پر جائیں") }
    static var orClickPage: String { pick("অথবা নিচের পৃষ্ঠায় ক্লিক করুন", "Or click a page below", "أو انقر على صفحة أدناه", "یا نیچے کسی صفحے پر کلک کریں") }
    static var noBookmarks: String { pick("কোনো বুকমার্ক নেই।\nটুলবারের বুকমার্ক বাটনে ক্লিক করে (⌘B) বর্তমান পৃষ্ঠা সংরক্ষণ করুন।", "No bookmarks yet.\nClick the bookmark button in the toolbar (⌘B) to save the current page.", "لا توجد علامات بعد.\nانقر زر العلامة في شريط الأدوات (⌘B) لحفظ الصفحة الحالية.", "ابھی کوئی بک مارک نہیں۔\nموجودہ صفحہ محفوظ کرنے کے لیے ٹول بار میں بک مارک بٹن (⌘B) دبائیں۔") }
    static var delete: String { pick("মুছুন", "Delete", "حذف", "حذف کریں") }

    // Places in the mushaf
    static var bookmark: String { pick("বুকমার্ক", "Bookmark", "علامة", "بک مارک") }
    static var page: String { pick("পৃষ্ঠা", "Page", "صفحة", "صفحہ") }
    static var dua: String { pick("খতমে কুরআন দোয়া", "Dua after Khatm", "دعاء ختم القرآن", "دعائے ختمِ قرآن") }
    static func para(_ id: Int) -> String { pick("পারা", "Para", "الجزء", "پارہ") + " " + n(id) }
    static func para(label: String) -> String { pick("পারা", "Para", "الجزء", "پارہ") + " " + LocalNumber.localizeDigits(label) }
    static func page(_ number: Int) -> String { page + " " + n(number) }
    static func page(_ number: Int, of total: Int) -> String { page + " " + n(number) + "/" + n(total) }
    static func mushafPage(_ number: Int) -> String { pick("মূল পৃষ্ঠা", "mushaf page", "صفحة المصحف", "اصل صفحہ") + " " + n(number) }
    static func pages(_ first: Int, _ last: Int) -> String { pick("পৃষ্ঠা", "Pages", "الصفحات", "صفحات") + " " + n(first) + "–" + n(last) }
    static func pageCount(_ count: Int) -> String {
        pick("\(n(count)) পৃষ্ঠা", "\(n(count)) pages", "\(n(count)) صفحة", "\(n(count)) صفحے")
    }
    static func paraTotal(_ para: ParaInfo) -> String {
        let count = n(para.pageCount), range = n(para.startPage) + "–" + n(para.endPage)
        return pick("এই পারায় মোট \(count) পৃষ্ঠা (মূল পৃষ্ঠা \(range))", "\(count) pages in this para (mushaf pages \(range))",
                    "في هذا الجزء \(count) صفحة (صفحات المصحف \(range))", "اس پارے میں \(count) صفحے (اصل صفحات \(range))")
    }
    static func leftRight(_ left: Int, _ right: Int) -> String {
        pick("বাম: \(n(left))  |  ডান: \(n(right))", "Left: \(n(left))  |  Right: \(n(right))",
             "اليسرى: \(n(left))  |  اليمنى: \(n(right))", "بائیں: \(n(left))  |  دائیں: \(n(right))")
    }
    static var cover: String { pick("প্রচ্ছদ", "Cover", "الغلاف", "سرورق") + " (" + page(1) + ")" }
    static func index(_ number: Int) -> String { pick("সূচীপত্র", "Index", "الفهرس", "فہرست") + " (" + page(number) + ")" }
}

extension SurahInfo {
    var title: String {
        switch AppLanguage.current {
        case .bangla: return nameBangla
        case .english: return "Surah " + nameEnglish
        case .arabic: return "سورة " + nameArabic
        case .urdu: return "سورۃ " + nameArabic
        }
    }
}

extension ParaInfo {
    var title: String {
        switch AppLanguage.current {
        case .bangla: return nameBangla
        case .english: return Self.englishNames[id - 1]
        case .arabic, .urdu: return nameArabic
        }
    }

    /// "Para 1 — Alif Lam Mim"
    var fullTitle: String { L.para(id) + " — " + title }

    private static let englishNames = [
        "Alif Lam Mim", "Sayaqul", "Tilkar Rusul", "Lan Tanalu", "Wal Muhsanat", "La Yuhibbullah",
        "Wa Iza Sami'u", "Wa Law Annana", "Qalal Mala'u", "Wa'lamu", "Ya'taziruna", "Wa Ma Min Dabbah",
        "Wa Ma Ubarri'u", "Rubama", "Subhanallazi", "Qala Alam", "Iqtaraba", "Qad Aflaha",
        "Wa Qalallazina", "Amman Khalaqa", "Utlu Ma Uhiya", "Wa Man Yaqnut", "Wa Ma Liya", "Faman Azlamu",
        "Ilayhi Yuraddu", "Ha Mim", "Qala Fama Khatbukum", "Qad Sami'allah", "Tabarakallazi", "Amma Yatasa'alun"
    ]
}
