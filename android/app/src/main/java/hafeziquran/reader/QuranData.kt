package hafeziquran.reader

/** The surahs and paras of the 614-page Emdadia Library print. As in the Mac app's QuranData.swift, but para 1 starts at Al-Baqarah. */
class Surah(val id: Int, val bangla: String, val arabic: String, val english: String, val paras: String, val startPage: Int)

class Para(val id: Int, val bangla: String, val arabic: String, val english: String, val startPage: Int, val endPage: Int) {
    val pageCount get() = endPage - startPage + 1
    fun page(inPara: Int) = startPage + inPara.coerceIn(1, pageCount) - 1
}

object QuranData {
    /** The print has two more pages, an index in Bangla. The app has its own, so they are left out. */
    const val TOTAL_PAGES = 612
    const val FIRST_PAGE = 2
    const val LAST_PAGE = 611

    /** Null for Al-Fatiha too: those who memorise count para 1 from the start of Al-Baqarah, 20 pages like the others. */
    fun para(page: Int): Para? = paras.firstOrNull { page in it.startPage..it.endPage }

    fun surah(page: Int): Surah? = if (page in FIRST_PAGE..LAST_PAGE) surahs.last { it.startPage <= page } else null

    /** Reads "250" as a mushaf page and "12 5", "12:5" or "১২/৫" as para 12, page 5. Null when there is no such page. */
    fun findPage(input: String): Int? {
        val numbers = Regex("\\d+").findAll(normalizeDigits(input)).mapNotNull { it.value.toIntOrNull() }.toList()
        return when (numbers.size) {
            0 -> null
            1 -> numbers[0].takeIf { it in 1..TOTAL_PAGES }
            else -> paras.getOrNull(numbers[0] - 1)?.takeIf { numbers[1] in 1..it.pageCount }?.page(numbers[1])
        }
    }

    val paras = listOf(
        Para(1, "আলিফ লাম মীম", "الم", "Alif Lam Mim", 3, 22),
        Para(2, "সাইয়াকূলু", "سيقول", "Sayaqul", 23, 42),
        Para(3, "তিলকার রুসুলু", "تلك الرسل", "Tilkar Rusul", 43, 62),
        Para(4, "লান তানালূ", "لن تنالوا", "Lan Tanalu", 63, 82),
        Para(5, "ওয়াল মুহছানাতু", "والمحصنات", "Wal Muhsanat", 83, 102),
        Para(6, "লা ইউহিব্বুল্লাহু", "لا يحب الله", "La Yuhibbullah", 103, 122),
        Para(7, "ওয়া ইযা সামিঊ", "وإذا سمعوا", "Wa Iza Sami'u", 123, 142),
        Para(8, "ওয়া লাউ আন্নানা", "ولو أننا", "Wa Law Annana", 143, 162),
        Para(9, "ক্বালাল মালাউ", "قال الملأ", "Qalal Mala'u", 163, 182),
        Para(10, "ওয়া'লামূ", "واعلموا", "Wa'lamu", 183, 202),
        Para(11, "ইয়া'তাযিরূনা", "يعتذرون", "Ya'taziruna", 203, 222),
        Para(12, "ওয়া মা মিন দাব্বাতিন", "وما من دابة", "Wa Ma Min Dabbah", 223, 242),
        Para(13, "ওয়া মা উবাররিউ", "وما أبرئ", "Wa Ma Ubarri'u", 243, 262),
        Para(14, "রুবামা", "ربما", "Rubama", 263, 282),
        Para(15, "সুবহানাল্লাযী", "سبحان الذي", "Subhanallazi", 283, 302),
        Para(16, "ক্বালা আলাম", "قال ألم", "Qala Alam", 303, 322),
        Para(17, "ইক্বতারাবা", "اقترب للناس", "Iqtaraba", 323, 342),
        Para(18, "ক্বাদ আফলাহা", "قد أفلح", "Qad Aflaha", 343, 362),
        Para(19, "ওয়া ক্বালাল্লাযীনা", "وقال الذين", "Wa Qalallazina", 363, 382),
        Para(20, "আম্মান খালাক্বা", "أمن خلق", "Amman Khalaqa", 383, 402),
        Para(21, "উতলু মা ঊহিয়া", "اتل ما أوحي", "Utlu Ma Uhiya", 403, 422),
        Para(22, "ওয়া মাইঁ ইয়াক্বনুত", "ومن يقنت", "Wa Man Yaqnut", 423, 442),
        Para(23, "ওয়া মা লিয়া", "وما لي", "Wa Ma Liya", 443, 462),
        Para(24, "ফামান আযলামু", "فمن أظلم", "Faman Azlamu", 463, 482),
        Para(25, "ইলাইহি ইউরাদ্দু", "إليه يرد", "Ilayhi Yuraddu", 483, 502),
        Para(26, "হা-মীম", "حم", "Ha Mim", 503, 522),
        Para(27, "ক্বালা ফামা খাত্ববুকুম", "قال فما خطبكم", "Qala Fama Khatbukum", 523, 542),
        Para(28, "ক্বাদ সামি'আল্লাহু", "قد سمع الله", "Qad Sami'allah", 543, 562),
        Para(29, "তাবারাকাল্লাযী", "تبارك الذي", "Tabarakallazi", 563, 586),
        Para(30, "আম্মা ইয়াতাসাআলূন", "عم يتساءلون", "Amma Yatasa'alun", 587, 611)
    )

    val surahs = listOf(
        Surah(1, "সূরা আল-ফাতিহা", "الفاتحة", "Al-Fatiha", "১", 2),
        Surah(2, "সূরা আল-বাকারাহ্", "البقرة", "Al-Baqarah", "১-২-৩", 3),
        Surah(3, "সূরা আলে-ইমরান", "آل عمران", "Aal-E-Imran", "৩-৪", 51),
        Surah(4, "সূরা আন-নিসা", "النساء", "An-Nisa", "৪-৫-৬", 78),
        Surah(5, "সূরা আল-মায়িদাহ্", "المائدة", "Al-Ma'idah", "৬-৭", 107),
        Surah(6, "সূরা আল-আন'আম", "الأنعام", "Al-An'am", "৭-৮", 129),
        Surah(7, "সূরা আল-আ'রাফ", "الأعراف", "Al-A'raf", "৮-৯", 152),
        Surah(8, "সূরা আল-আনফাল", "الأنفال", "Al-Anfal", "৯-১০", 178),
        Surah(9, "সূরা আত-তওবাহ্", "التوبة", "At-Tawbah", "১০-১১", 188),
        Surah(10, "সূরা ইউনুস", "يونس", "Yunus", "১১", 209),
        Surah(11, "সূরা হূদ", "هود", "Hud", "১১-১২", 222),
        Surah(12, "সূরা ইউসুফ", "يوسف", "Yusuf", "১২-১৩", 236),
        Surah(13, "সূরা আর-রা'দ", "الرعد", "Ar-Ra'd", "১৩", 250),
        Surah(14, "সূরা ইবরাহীম", "إبراهيم", "Ibrahim", "১৩", 256),
        Surah(15, "সূরা আল-হিজর", "الحجر", "Al-Hijr", "১৩-১৪", 262),
        Surah(16, "সূরা আন-নহল", "النحل", "An-Nahl", "১৪", 268),
        Surah(17, "সূরা বনী ইসরাঈল", "الإسراء", "Al-Isra", "১৫", 283),
        Surah(18, "সূরা আল-কাহাফ", "الكهف", "Al-Kahf", "১৫-১৬", 294),
        Surah(19, "সূরা মারইয়াম", "مريم", "Maryam", "১৬", 306),
        Surah(20, "সূরা ত্বোয়া-হা", "طه", "Taha", "১৬", 313),
        Surah(21, "সূরা আল-আম্বিয়া", "الأنبياء", "Al-Anbiya", "১৭", 323),
        Surah(22, "সূরা আল-হজ্জ", "الحج", "Al-Hajj", "১৭", 332),
        Surah(23, "সূরা আল-মু'মিনূন", "المؤمنون", "Al-Mu'minun", "১৮", 343),
        Surah(24, "সূরা আন-নূর", "النور", "An-Nur", "১৮", 351),
        Surah(25, "সূরা আল-ফোরকান", "الفرقان", "Al-Furqan", "১৮-১৯", 360),
        Surah(26, "সূরা আশ-শু'আরা", "الشعراء", "Ash-Shu'ara", "১৯", 367),
        Surah(27, "সূরা আন-নাম্ল", "النمل", "An-Naml", "১৯-২০", 377),
        Surah(28, "সূরা আল-কাছাছ", "القصص", "Al-Qasas", "২০", 386),
        Surah(29, "সূরা আল-আনকাবূত", "العنكبوت", "Al-Ankabut", "২০-২১", 397),
        Surah(30, "সূরা আর-রূম", "الروم", "Ar-Rum", "২১", 405),
        Surah(31, "সূরা লোকমান", "لقمان", "Luqman", "২১", 412),
        Surah(32, "সূরা আস-সজদাহ্", "السجدة", "As-Sajdah", "২১", 416),
        Surah(33, "সূরা আল-আহযাব", "الأحزاب", "Al-Ahzab", "২১-২২", 419),
        Surah(34, "সূরা সাবা", "سبأ", "Saba", "২২", 429),
        Surah(35, "সূরা ফাতির", "فاطر", "Fatir", "২২", 435),
        Surah(36, "সূরা ইয়া-সীন", "يس", "Ya-Sin", "২২-২৩", 441),
        Surah(37, "সূরা আছ-ছাফফাত", "الصافات", "As-Saffat", "২৩", 446),
        Surah(38, "সূরা ছোয়াদ", "ص", "Sad", "২৩", 453),
        Surah(39, "সূরা আয-যুমার", "الزمر", "Az-Zumar", "২৩-২৪", 459),
        Surah(40, "সূরা আল-মু'মিন", "غافر", "Ghafir", "২৪", 468),
        Surah(41, "সূরা হা-মীম সজদাহ্", "فصلت", "Fussilat", "২৪-২৫", 478),
        Surah(42, "সূরা আশ-শূরা", "الشورى", "Ash-Shura", "২৫", 484),
        Surah(43, "সূরা আয-যুখরুফ", "الزخرف", "Az-Zukhruf", "২৫", 490),
        Surah(44, "সূরা আদ-দুখান", "الدخان", "Ad-Dukhan", "২৫", 496),
        Surah(45, "সূরা আল-জাছিয়া", "الجاثية", "Al-Jathiyah", "২৫", 499),
        Surah(46, "সূরা আল-আহক্বাফ", "الأحقاف", "Al-Ahqaf", "২৬", 503),
        Surah(47, "সূরা মুহাম্মদ", "محمد", "Muhammad", "২৬", 507),
        Surah(48, "সূরা আল-ফাতহ্", "الفتح", "Al-Fath", "২৬", 512),
        Surah(49, "সূরা আল-হুজুরাত", "الحجرات", "Al-Hujurat", "২৬", 516),
        Surah(50, "সূরা ক্বাফ", "ق", "Qaf", "২৬", 519),
        Surah(51, "সূরা আয-যারিয়াত", "الذاريات", "Adh-Dhariyat", "২৬-২৭", 521),
        Surah(52, "সূরা আত-তূর", "الطور", "At-Tur", "২৭", 524),
        Surah(53, "সূরা আন-নাজ্ম", "النجم", "An-Najm", "২৭", 527),
        Surah(54, "সূরা আল-কামার", "القمر", "Al-Qamar", "২৭", 529),
        Surah(55, "সূরা আর-রাহমান", "الرحمن", "Ar-Rahman", "২৭", 532),
        Surah(56, "সূরা আল-ওয়াকিয়াহ্", "الواقعة", "Al-Waqi'ah", "২৭", 535),
        Surah(57, "সূরা আল-হাদীদ", "الحديد", "Al-Hadid", "২৭", 538),
        Surah(58, "সূরা আল-মুজাদালাহ্", "المجادلة", "Al-Mujadila", "২৮", 543),
        Surah(59, "সূরা আল-হাশর", "الحشر", "Al-Hashr", "২৮", 546),
        Surah(60, "সূরা মুমতাহিনাহ্", "الممتحنة", "Al-Mumtahanah", "২৮", 550),
        Surah(61, "সূরা আছ-ছফ", "الصف", "As-Saff", "২৮", 552),
        Surah(62, "সূরা আল-জুমু'আ", "الجمعة", "Al-Jumu'ah", "২৮", 554),
        Surah(63, "সূরা আল-মুনাফিকূন", "المنافقون", "Al-Munafiqun", "২৮", 555),
        Surah(64, "সূরা আত-তাগাবুন", "التغابن", "At-Taghabun", "২৮", 557),
        Surah(65, "সূরা আত-ত্বালাক", "الطلاق", "At-Talaq", "২৮", 559),
        Surah(66, "সূরা আত-তাহরীম", "التحريم", "At-Tahrim", "২৮", 561),
        Surah(67, "সূরা আল-মুল্ক", "الملك", "Al-Mulk", "২৯", 563),
        Surah(68, "সূরা আল-কলম", "القلم", "Al-Qalam", "২৯", 565),
        Surah(69, "সূরা আল-হাক্কাহ্", "الحاقة", "Al-Haqqah", "২৯", 568),
        Surah(70, "সূরা আল-মা'আরিজ", "المعارج", "Al-Ma'arij", "২৯", 570),
        Surah(71, "সূরা নূহ্", "نوح", "Nuh", "২৯", 572),
        Surah(72, "সূরা আল-জিন", "الجن", "Al-Jinn", "২৯", 574),
        Surah(73, "সূরা মুযযাম্মিল", "المزمل", "Al-Muzzammil", "২৯", 577),
        Surah(74, "সূরা মুদ্দাচ্ছির", "المدثر", "Al-Muddaththir", "২৯", 579),
        Surah(75, "সূরা আল-কিয়ামাহ্", "القيامة", "Al-Qiyamah", "২৯", 581),
        Surah(76, "সূরা আদ-দাহর", "الإنسان", "Al-Insan", "২৯", 583),
        Surah(77, "সূরা আল-মুরসালাত", "المرسلات", "Al-Mursalat", "২৯", 585),
        Surah(78, "সূরা আন-নাবা", "النبأ", "An-Naba", "৩০", 587),
        Surah(79, "সূরা আন-নাযি'আত", "النازعات", "An-Nazi'at", "৩০", 588),
        Surah(80, "সূরা আবাসা", "عبس", "Abasa", "৩০", 590),
        Surah(81, "সূরা আত-তাকভীর", "التكوير", "At-Takwir", "৩০", 591),
        Surah(82, "সূরা আল-ইনফিতার", "الانفطار", "Al-Infitar", "৩০", 592),
        Surah(83, "সূরা মুতাফফিফীন", "المطففين", "Al-Mutaffifin", "৩০", 593),
        Surah(84, "সূরা আল-ইনশিকাক", "الانشقاق", "Al-Inshiqaq", "৩০", 595),
        Surah(85, "সূরা আল-বুরূজ", "البروج", "Al-Buruj", "৩০", 596),
        Surah(86, "সূরা আত-ত্বারেক", "الطارق", "At-Tariq", "৩০", 597),
        Surah(87, "সূরা আল-আ'লা", "الأعلى", "Al-A'la", "৩০", 598),
        Surah(88, "সূরা আল-গাশিয়াহ্", "الغاشية", "Al-Ghashiyah", "৩০", 598),
        Surah(89, "সূরা আল-ফাজর", "الفجر", "Al-Fajr", "৩০", 599),
        Surah(90, "সূরা আল-বালাদ", "البلد", "Al-Balad", "৩০", 601),
        Surah(91, "সূরা আশ-শামছ", "الشمس", "Ash-Shams", "৩০", 601),
        Surah(92, "সূরা আল-লাইল", "الليل", "Al-Layl", "৩০", 602),
        Surah(93, "সূরা আদ-যোহা", "الضحى", "Ad-Duha", "৩০", 603),
        Surah(94, "সূরা আল-ইনশিরাহ্", "الشرح", "Ash-Sharh", "৩০", 603),
        Surah(95, "সূরা আত-ত্বীন", "التين", "At-Tin", "৩০", 604),
        Surah(96, "সূরা আল-আলাক্ব", "العلق", "Al-Alaq", "৩০", 604),
        Surah(97, "সূরা আল-ক্বাদর", "القدر", "Al-Qadr", "৩০", 605),
        Surah(98, "সূরা আল-বাইয়্যেনাহ্", "البينة", "Al-Bayyinah", "৩০", 605),
        Surah(99, "সূরা আয-যিলযাল", "الزلزلة", "Az-Zalzalah", "৩০", 606),
        Surah(100, "সূরা আল-আদীয়াত", "العاديات", "Al-Adiyat", "৩০", 606),
        Surah(101, "সূরা আল-কারিয়াহ্", "القارعة", "Al-Qari'ah", "৩০", 607),
        Surah(102, "সূরা আত-তাকাছুর", "التكاثر", "At-Takathur", "৩০", 607),
        Surah(103, "সূরা আল-আছর", "العصر", "Al-Asr", "৩০", 608),
        Surah(104, "সূরা আল-হুমাযাহ্", "الهمزة", "Al-Humazah", "৩০", 608),
        Surah(105, "সূরা আল-ফীল", "الفيل", "Al-Fil", "৩০", 608),
        Surah(106, "সূরা কুরাইশ", "قريش", "Quraysh", "৩০", 609),
        Surah(107, "সূরা আল-মা'উন", "الماعون", "Al-Ma'un", "৩০", 609),
        Surah(108, "সূরা আল-কাওছার", "الكوثر", "Al-Kawthar", "৩০", 609),
        Surah(109, "সূরা আল-কাফিরূন", "الكافرون", "Al-Kafirun", "৩০", 609),
        Surah(110, "সূরা আন-নাছর", "النصر", "An-Nasr", "৩০", 610),
        Surah(111, "সূরা আল-লাহাব", "المسد", "Al-Masad", "৩০", 610),
        Surah(112, "সূরা আল-ইখলাছ", "الإخلاص", "Al-Ikhlas", "৩০", 610),
        Surah(113, "সূরা আল-ফালাক্ব", "الفلق", "Al-Falaq", "৩০", 611),
        Surah(114, "সূরা আন-নাছ", "الناس", "An-Nas", "৩০", 611)
    )
}
