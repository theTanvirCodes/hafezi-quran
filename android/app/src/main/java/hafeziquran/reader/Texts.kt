package hafeziquran.reader

enum class Language(val code: String, val nativeName: String, private val digits: String) {
    BANGLA("bn", "বাংলা", "০১২৩৪৫৬৭৮৯"),
    ENGLISH("en", "English", "0123456789"),
    ARABIC("ar", "العربية", "٠١٢٣٤٥٦٧٨٩"),
    URDU("ur", "اردو", "۰۱۲۳۴۵۶۷۸۹");

    val isRightToLeft get() = this == ARABIC || this == URDU

    /** Any supported digits in [text], written with the digits of this language. */
    fun digits(text: String) = normalizeDigits(text).map { if (it in '0'..'9') digits[it - '0'] else it }.joinToString("")
}

/** Digits of every script to 0-9. */
fun normalizeDigits(text: String) = text.map { if (it.isDigit()) '0' + Character.digit(it, 10) else it }.joinToString("")

/**
 * Every text of the interface in one language. Adding a language means one more argument in [pick],
 * so the compiler points out each text that still needs translating.
 */
class Texts(val language: Language) {
    private fun pick(bn: String, en: String, ar: String, ur: String) = when (language) {
        Language.BANGLA -> bn
        Language.ENGLISH -> en
        Language.ARABIC -> ar
        Language.URDU -> ur
    }

    fun n(number: Int) = language.digits(number.toString())

    val appTitle = pick("হাফেজী কুরআন শরীফ", "Hafezi Quran", "المصحف الحافظي", "حافظی قرآن مجید")

    // The print. The name is spelled as on its cover.
    val printedBy = pick("এমদাদিয়া লাইব্রেরীর ছাপা", "Printed by Emdadia Library", "طبعة المكتبة الإمدادية", "مطبوعہ امدادیہ لائبریری")
    val print = pick("কুরআনের ছাপা", "Quran print", "طبعة المصحف", "قرآن کی طباعت")
    val printer = pick("এমদাদিয়া লাইব্রেরী, চকবাজার, ঢাকা", "Emdadia Library, Chawkbazar, Dhaka", "المكتبة الإمدادية، تشوك بازار، دكا", "امدادیہ لائبریری، چوک بازار، ڈھاکہ")

    // Home
    val continueReading = pick("পড়া চালিয়ে যান", "Continue reading", "متابعة القراءة", "پڑھنا جاری رکھیں")
    val startReading = pick("পড়া শুরু করুন", "Start reading", "ابدأ القراءة", "پڑھنا شروع کریں")
    val continueQuestion = pick("আগের জায়গা থেকে পড়বেন?", "Continue where you left off?", "هل تتابع من حيث توقفت؟", "جہاں چھوڑا تھا وہیں سے پڑھیں؟")
    val yesContinue = pick("হ্যাঁ, পড়ব", "Yes, continue", "نعم، أتابع", "جی ہاں")
    val no = pick("না", "No", "لا", "نہیں")
    val home = pick("হোম", "Home", "الرئيسية", "ہوم")
    val settingsDetail = pick("রং, ভাষা ও ভলিউম বোতাম", "Colour, language and volume buttons", "اللون واللغة وأزرار الصوت", "رنگ، زبان اور والیوم بٹن")
    fun detail(tab: IndexTab, bookmarkCount: Int) = when (tab) {
        IndexTab.SURAH -> pick("নাম বা নম্বর দিয়ে খুঁজুন", "Find by name or number", "البحث بالاسم أو الرقم", "نام یا نمبر سے تلاش کریں")
        IndexTab.PARA -> pick("৩০ পারার তালিকা", "List of the 30 paras", "قائمة الأجزاء الثلاثين", "تیس پاروں کی فہرست")
        IndexTab.PAGE -> pick("নম্বর লিখে সরাসরি যান", "Go straight to a number", "الانتقال إلى رقم الصفحة", "نمبر لکھ کر سیدھے جائیں")
        IndexTab.BOOKMARKS -> if (bookmarkCount == 0) pick("এখনো কোনো বুকমার্ক নেই", "None yet", "لا توجد علامات بعد", "ابھی کوئی نہیں")
            else pick("${n(bookmarkCount)}টি রাখা আছে", "${n(bookmarkCount)} saved", "المحفوظ: ${n(bookmarkCount)}", "محفوظ: ${n(bookmarkCount)}")
    }

    // Finding a place
    val surah = pick("সূরা", "Surah", "السور", "سورت")
    val para = pick("পারা", "Para", "الأجزاء", "پارہ")
    val page = pick("পৃষ্ঠা", "Page", "صفحة", "صفحہ")
    val bookmarks = pick("বুকমার্ক", "Bookmarks", "العلامات", "بک مارک")
    val searchSurah = pick("সূরার নাম বা নম্বর", "Surah name or number", "اسم السورة أو رقمها", "سورت کا نام یا نمبر")
    val nothingFound = pick("এই নামে কোনো সূরা নেই", "No surah by that name", "لا توجد سورة بهذا الاسم", "اس نام کی کوئی سورت نہیں")
    val pageNumber = pick("পৃষ্ঠা নম্বর", "Page number", "رقم الصفحة", "صفحہ نمبر")
    val go = pick("যান", "Go", "انتقال", "جائیں")
    val pageHint = pick("কুরআনের পৃষ্ঠা, যেমন ২৩৬। পারা ও পৃষ্ঠা দিলেও হবে, যেমন ১২ ৫।", "A mushaf page, like 236. Para and page also work, like 12 5.",
        "صفحة المصحف، مثل ٢٣٦. ويمكن كتابة الجزء والصفحة، مثل ١٢ ٥.", "قرآن کا صفحہ، جیسے ۲۳۶۔ پارہ اور صفحہ بھی لکھ سکتے ہیں، جیسے ۱۲ ۵۔")
    val noSuchPage = pick("এমন কোনো পৃষ্ঠা নেই", "There is no such page", "لا توجد صفحة كهذه", "ایسا کوئی صفحہ نہیں")
    val orChoose = pick("অথবা পারা ও পৃষ্ঠা বেছে নিন", "Or choose a para and page", "أو اختر الجزء والصفحة", "یا پارہ اور صفحہ منتخب کریں")
    val noBookmarks = pick("কোনো বুকমার্ক নেই।\nপড়ার সময় পাতায় একবার চাপুন, তারপর ওপরের বুকমার্ক চিহ্নে চাপুন।", "No bookmarks yet.\nTap the page while reading, then tap the bookmark sign at the top.",
        "لا توجد علامات بعد.\nالمس الصفحة أثناء القراءة ثم المس رمز العلامة في الأعلى.", "ابھی کوئی بک مارک نہیں۔\nپڑھتے وقت صفحے کو چھوئیں، پھر اوپر بک مارک کا نشان دبائیں۔")

    // Buttons
    val addBookmark = pick("বুকমার্ক রাখুন", "Add bookmark", "إضافة علامة", "بک مارک لگائیں")
    val removeBookmark = pick("বুকমার্ক মুছুন", "Remove bookmark", "إزالة العلامة", "بک مارک ہٹائیں")
    val close = pick("বন্ধ করুন", "Close", "إغلاق", "بند کریں")

    // Settings
    val settings = pick("সেটিং", "Settings", "الإعدادات", "سیٹنگز")
    val theme = pick("পাতার রং", "Page colour", "لون الصفحة", "صفحے کا رنگ")
    val themePaper = pick("ক্রিম", "Cream", "كريمي", "کریم")
    val themeWhite = pick("সাদা", "White", "أبيض", "سفید")
    val themeNight = pick("রাত", "Night", "ليلي", "رات")
    val languageTitle = pick("ভাষা", "Language", "اللغة", "زبان")
    val volumeKeys = pick("ভলিউম বোতামে পাতা বদলান", "Turn pages with the volume buttons", "تقليب الصفحات بأزرار الصوت", "والیوم بٹن سے صفحہ بدلیں")
    val volumeKeysDetail = pick("কমানোর বোতামে পরের পৃষ্ঠা, বাড়ানোর বোতামে আগের পৃষ্ঠা", "Volume down for the next page, volume up for the previous one",
        "خفض الصوت للصفحة التالية ورفعه للسابقة", "آواز کم کرنے سے اگلا صفحہ، بڑھانے سے پچھلا")
    val fonts = pick("ফন্ট", "Fonts", "الخطوط", "فونٹس")

    val cannotOpen = pick("কুরআনের পাতাগুলো খোলা যায়নি। ফোনে অন্তত ২০ MB জায়গা খালি করে আবার চেষ্টা করুন।", "The pages could not be opened. Free at least 20 MB on the phone and try again.",
        "تعذّر فتح الصفحات. أفرغ ٢٠ ميغابايت على الأقل ثم حاول مجددًا.", "صفحات نہیں کھل سکے۔ فون میں کم از کم ۲۰ MB جگہ خالی کر کے دوبارہ کوشش کریں۔")
    val tryAgain = pick("আবার চেষ্টা করুন", "Try again", "حاول مجددًا", "دوبارہ کوشش کریں")

    // Places in the mushaf
    private val paraWord = pick("পারা", "Para", "الجزء", "پارہ")
    fun para(id: Int) = "$paraWord ${n(id)}"
    fun paras(label: String) = "$paraWord ${language.digits(label)}"
    fun page(number: Int) = "$page ${n(number)}"
    fun mushafPage(number: Int) = pick("মূল পৃষ্ঠা", "mushaf page", "صفحة المصحف", "اصل صفحہ") + " " + n(number)
    fun pages(first: Int, last: Int) = pick("পৃষ্ঠা", "Pages", "الصفحات", "صفحات") + " ${n(first)}–${n(last)}"

    fun name(surah: Surah) = pick(surah.bangla, "Surah ${surah.english}", "سورة ${surah.arabic}", "سورۃ ${surah.arabic}")
    fun name(para: Para) = pick(para.bangla, para.english, para.arabic, para.arabic)

    /** The surah of a page, or what the page is when it lies outside the text. */
    fun title(page: Int): String = QuranData.surah(page)?.let(::name) ?: when (page) {
        1 -> pick("প্রচ্ছদ", "Cover", "الغلاف", "سرورق")
        else -> pick("খতমে কুরআন দোয়া", "Dua after Khatm", "دعاء ختم القرآن", "دعائے ختمِ قرآن")
    }

    /** "Para 4 • Page 17/20" */
    fun place(page: Int): String {
        val para = QuranData.para(page) ?: return page(page)
        return "${para(para.id)} • ${this.page} ${n(page - para.startPage + 1)}/${n(para.pageCount)}"
    }
}
