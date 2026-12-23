import Foundation

struct SurahInfo: Identifiable, Hashable {
    let id: Int // 1...114
    let nameBangla: String
    let nameArabic: String
    let nameEnglish: String
    let paraLabel: String
    let startPage: Int // 1-based PDF page number
}

struct ParaInfo: Identifiable, Hashable {
    let id: Int // 1...30
    let nameBangla: String
    let nameArabic: String
    let startPage: Int // 1-based PDF page number
    let endPage: Int   // 1-based PDF page number

    var pageCount: Int {
        endPage - startPage + 1
    }

    func pdfPage(forPageInPara pageInPara: Int) -> Int {
        let clamped = max(1, min(pageCount, pageInPara))
        return startPage + clamped - 1
    }
}

enum BengaliNumber {
    private static let enToBn: [Character: Character] = [
        "0": "০", "1": "১", "2": "২", "3": "৩", "4": "৪",
        "5": "৫", "6": "৬", "7": "৭", "8": "৮", "9": "৯"
    ]
    private static let bnToEn: [Character: Character] = [
        "০": "0", "১": "1", "২": "2", "৩": "3", "৪": "4",
        "৫": "5", "৬": "6", "৭": "7", "৮": "8", "৯": "9"
    ]

    static func format(_ number: Int) -> String {
        String(String(number).map { enToBn[$0] ?? $0 })
    }

    static func normalizeDigits(_ text: String) -> String {
        String(text.map { bnToEn[$0] ?? $0 })
    }
}

enum QuranData {
    static let totalPDFPages = 614
    static let firstQuranPage = 2
    static let lastQuranPage = 611

    // Verified directly against Hafezi-Quran-Emdadia-Library-IslamBangla.Com.pdf
    static let paras: [ParaInfo] = [
        ParaInfo(id: 1,  nameBangla: "আলিফ লাম মীম",        nameArabic: "الم",              startPage: 2,   endPage: 22),
        ParaInfo(id: 2,  nameBangla: "সাইয়াকূলু",           nameArabic: "سيقول",            startPage: 23,  endPage: 42),
        ParaInfo(id: 3,  nameBangla: "তিলকার রুসুলু",       nameArabic: "تلك الرسل",        startPage: 43,  endPage: 62),
        ParaInfo(id: 4,  nameBangla: "লান তানালূ",          nameArabic: "لن تنالوا",        startPage: 63,  endPage: 82),
        ParaInfo(id: 5,  nameBangla: "ওয়াল মুহছানাতু",      nameArabic: "والمحصنات",        startPage: 83,  endPage: 102),
        ParaInfo(id: 6,  nameBangla: "লা ইউহিব্বুল্লাহু",    nameArabic: "لا يحب الله",      startPage: 103, endPage: 122),
        ParaInfo(id: 7,  nameBangla: "ওয়া ইযা সামিঊ",       nameArabic: "وإذا سمعوا",       startPage: 123, endPage: 142),
        ParaInfo(id: 8,  nameBangla: "ওয়া লাউ আন্নানা",     nameArabic: "ولو أننا",         startPage: 143, endPage: 162),
        ParaInfo(id: 9,  nameBangla: "ক্বালাল মালাউ",       nameArabic: "قال الملأ",        startPage: 163, endPage: 182),
        ParaInfo(id: 10, nameBangla: "ওয়া'লামূ",            nameArabic: "واعلموا",          startPage: 183, endPage: 202),
        ParaInfo(id: 11, nameBangla: "ইয়া'তাযিরূনা",        nameArabic: "يعتذرون",          startPage: 203, endPage: 222),
        ParaInfo(id: 12, nameBangla: "ওয়া মা মিন দাব্বাতিন", nameArabic: "وما من دابة",      startPage: 223, endPage: 242),
        ParaInfo(id: 13, nameBangla: "ওয়া মা উবাররিউ",      nameArabic: "وما أبرئ",         startPage: 243, endPage: 262),
        ParaInfo(id: 14, nameBangla: "রুবামা",              nameArabic: "ربما",             startPage: 263, endPage: 282),
        ParaInfo(id: 15, nameBangla: "সুবহানাল্লাযী",       nameArabic: "سبحان الذي",       startPage: 283, endPage: 302),
        ParaInfo(id: 16, nameBangla: "ক্বালা আলাম",         nameArabic: "قال ألم",          startPage: 303, endPage: 322),
        ParaInfo(id: 17, nameBangla: "ইক্বতারাবা",          nameArabic: "اقترب للناس",      startPage: 323, endPage: 342),
        ParaInfo(id: 18, nameBangla: "ক্বাদ আফলাহা",        nameArabic: "قد أفلح",          startPage: 343, endPage: 362),
        ParaInfo(id: 19, nameBangla: "ওয়া ক্বালাল্লাযীনা",  nameArabic: "وقال الذين",       startPage: 363, endPage: 382),
        ParaInfo(id: 20, nameBangla: "আম্মান খালাক্বা",     nameArabic: "أمن خلق",          startPage: 383, endPage: 402),
        ParaInfo(id: 21, nameBangla: "উতলু মা ঊহিয়া",       nameArabic: "اتل ما أوحي",      startPage: 403, endPage: 422),
        ParaInfo(id: 22, nameBangla: "ওয়া মাইঁ ইয়াক্বনুত",  nameArabic: "ومن يقنت",         startPage: 423, endPage: 442),
        ParaInfo(id: 23, nameBangla: "ওয়া মা লিয়া",         nameArabic: "وما لي",           startPage: 443, endPage: 462),
        ParaInfo(id: 24, nameBangla: "ফামান আযলামু",        nameArabic: "فمن أظلم",         startPage: 463, endPage: 482),
        ParaInfo(id: 25, nameBangla: "ইলাইহি ইউরাদ্দু",     nameArabic: "إليه يرد",         startPage: 483, endPage: 502),
        ParaInfo(id: 26, nameBangla: "হা-মীম",              nameArabic: "حم",               startPage: 503, endPage: 522),
        ParaInfo(id: 27, nameBangla: "ক্বালা ফামা খাত্ববুকুম", nameArabic: "قال فما خطبكم", startPage: 523, endPage: 542),
        ParaInfo(id: 28, nameBangla: "ক্বাদ সামি'আল্লাহু",  nameArabic: "قد سمع الله",      startPage: 543, endPage: 561),
        ParaInfo(id: 29, nameBangla: "তাবারাকাল্লাযী",      nameArabic: "تبارك الذي",       startPage: 562, endPage: 586),
        ParaInfo(id: 30, nameBangla: "আম্মা ইয়াতাসাআলূন",   nameArabic: "عم يتساءلون",      startPage: 587, endPage: 611)
    ]

    // Verified directly against the printed সূচী-পত্র on pages 613–614 of this PDF
    static let surahs: [SurahInfo] = [
        SurahInfo(id: 1,   nameBangla: "সূরা আল-ফাতিহা",     nameArabic: "الفاتحة",     nameEnglish: "Al-Fatiha",       paraLabel: "১",     startPage: 2),
        SurahInfo(id: 2,   nameBangla: "সূরা আল-বাকারাহ্",   nameArabic: "البقرة",      nameEnglish: "Al-Baqarah",      paraLabel: "১-২-৩", startPage: 3),
        SurahInfo(id: 3,   nameBangla: "সূরা আলে-ইমরান",     nameArabic: "آل عمران",    nameEnglish: "Aal-E-Imran",     paraLabel: "৩-৪",   startPage: 51),
        SurahInfo(id: 4,   nameBangla: "সূরা আন-নিসা",       nameArabic: "النساء",      nameEnglish: "An-Nisa",         paraLabel: "৪-৫-৬", startPage: 78),
        SurahInfo(id: 5,   nameBangla: "সূরা আল-মায়িদাহ্",   nameArabic: "المائدة",     nameEnglish: "Al-Ma'idah",      paraLabel: "৬-৭",   startPage: 107),
        SurahInfo(id: 6,   nameBangla: "সূরা আল-আন'আম",      nameArabic: "الأنعام",     nameEnglish: "Al-An'am",        paraLabel: "৭-৮",   startPage: 129),
        SurahInfo(id: 7,   nameBangla: "সূরা আল-আ'রাফ",      nameArabic: "الأعراف",     nameEnglish: "Al-A'raf",        paraLabel: "৮-৯",   startPage: 152),
        SurahInfo(id: 8,   nameBangla: "সূরা আল-আনফাল",      nameArabic: "الأنفال",     nameEnglish: "Al-Anfal",        paraLabel: "৯-১০",  startPage: 178),
        SurahInfo(id: 9,   nameBangla: "সূরা আত-তওবাহ্",     nameArabic: "التوبة",      nameEnglish: "At-Tawbah",       paraLabel: "১০-১১", startPage: 188),
        SurahInfo(id: 10,  nameBangla: "সূরা ইউনুস",         nameArabic: "يونس",        nameEnglish: "Yunus",           paraLabel: "১১",    startPage: 209),
        SurahInfo(id: 11,  nameBangla: "সূরা হূদ",           nameArabic: "هود",         nameEnglish: "Hud",             paraLabel: "১১-১২", startPage: 222),
        SurahInfo(id: 12,  nameBangla: "সূরা ইউসুফ",         nameArabic: "يوسف",        nameEnglish: "Yusuf",           paraLabel: "১২-১৩", startPage: 236),
        SurahInfo(id: 13,  nameBangla: "সূরা আর-রা'দ",       nameArabic: "الرعد",       nameEnglish: "Ar-Ra'd",         paraLabel: "১৩",    startPage: 250),
        SurahInfo(id: 14,  nameBangla: "সূরা ইবরাহীম",       nameArabic: "إبراهيم",     nameEnglish: "Ibrahim",         paraLabel: "১৩",    startPage: 256),
        SurahInfo(id: 15,  nameBangla: "সূরা আল-হিজর",       nameArabic: "الحجر",       nameEnglish: "Al-Hijr",         paraLabel: "১৩-১৪", startPage: 262),
        SurahInfo(id: 16,  nameBangla: "সূরা আন-নহল",        nameArabic: "النحل",       nameEnglish: "An-Nahl",         paraLabel: "১৪",    startPage: 268),
        SurahInfo(id: 17,  nameBangla: "সূরা বনী ইসরাঈল",    nameArabic: "الإسراء",     nameEnglish: "Al-Isra",         paraLabel: "১৫",    startPage: 283),
        SurahInfo(id: 18,  nameBangla: "সূরা আল-কাহাফ",      nameArabic: "الكهف",       nameEnglish: "Al-Kahf",         paraLabel: "১৫-১৬", startPage: 294),
        SurahInfo(id: 19,  nameBangla: "সূরা মারইয়াম",       nameArabic: "مريم",        nameEnglish: "Maryam",          paraLabel: "১৬",    startPage: 306),
        SurahInfo(id: 20,  nameBangla: "সূরা ত্বোয়া-হা",     nameArabic: "طه",          nameEnglish: "Taha",            paraLabel: "১৬",    startPage: 313),
        SurahInfo(id: 21,  nameBangla: "সূরা আল-আম্বিয়া",    nameArabic: "الأنبياء",    nameEnglish: "Al-Anbiya",       paraLabel: "১৭",    startPage: 323),
        SurahInfo(id: 22,  nameBangla: "সূরা আল-হজ্জ",       nameArabic: "الحج",        nameEnglish: "Al-Hajj",         paraLabel: "১৭",    startPage: 332),
        SurahInfo(id: 23,  nameBangla: "সূরা আল-মু'মিনূন",   nameArabic: "المؤمنون",    nameEnglish: "Al-Mu'minun",     paraLabel: "১৮",    startPage: 343),
        SurahInfo(id: 24,  nameBangla: "সূরা আন-নূর",        nameArabic: "النور",       nameEnglish: "An-Nur",          paraLabel: "১৮",    startPage: 351),
        SurahInfo(id: 25,  nameBangla: "সূরা আল-ফোরকান",     nameArabic: "الفرقان",     nameEnglish: "Al-Furqan",       paraLabel: "১৮-১৯", startPage: 360),
        SurahInfo(id: 26,  nameBangla: "সূরা আশ-শু'আরা",     nameArabic: "الشعراء",     nameEnglish: "Ash-Shu'ara",     paraLabel: "১৯",    startPage: 367),
        SurahInfo(id: 27,  nameBangla: "সূরা আন-নাম্ল",      nameArabic: "النمل",       nameEnglish: "An-Naml",         paraLabel: "১৯-২০", startPage: 377),
        SurahInfo(id: 28,  nameBangla: "সূরা আল-কাছাছ",      nameArabic: "القصص",       nameEnglish: "Al-Qasas",        paraLabel: "২০",    startPage: 386),
        SurahInfo(id: 29,  nameBangla: "সূরা আল-আনকাবূত",    nameArabic: "العنكبوت",    nameEnglish: "Al-Ankabut",      paraLabel: "২০-২১", startPage: 397),
        SurahInfo(id: 30,  nameBangla: "সূরা আর-রূম",        nameArabic: "الروم",       nameEnglish: "Ar-Rum",          paraLabel: "২১",    startPage: 405),
        SurahInfo(id: 31,  nameBangla: "সূরা লোকমান",        nameArabic: "لقمان",       nameEnglish: "Luqman",          paraLabel: "২১",    startPage: 412),
        SurahInfo(id: 32,  nameBangla: "সূরা আস-সজদাহ্",     nameArabic: "السجدة",      nameEnglish: "As-Sajdah",       paraLabel: "২১",    startPage: 416),
        SurahInfo(id: 33,  nameBangla: "সূরা আল-আহযাব",      nameArabic: "الأحزاب",     nameEnglish: "Al-Ahzab",        paraLabel: "২১-২২", startPage: 419),
        SurahInfo(id: 34,  nameBangla: "সূরা সাবা",          nameArabic: "سبأ",         nameEnglish: "Saba",            paraLabel: "২২",    startPage: 429),
        SurahInfo(id: 35,  nameBangla: "সূরা ফাতির",         nameArabic: "فاطر",        nameEnglish: "Fatir",           paraLabel: "২২",    startPage: 435),
        SurahInfo(id: 36,  nameBangla: "সূরা ইয়া-সীন",       nameArabic: "يس",          nameEnglish: "Ya-Sin",          paraLabel: "২২-২৩", startPage: 441),
        SurahInfo(id: 37,  nameBangla: "সূরা আছ-ছাফফাত",     nameArabic: "الصافات",     nameEnglish: "As-Saffat",       paraLabel: "২৩",    startPage: 446),
        SurahInfo(id: 38,  nameBangla: "সূরা ছোয়াদ",         nameArabic: "ص",           nameEnglish: "Sad",             paraLabel: "২৩",    startPage: 453),
        SurahInfo(id: 39,  nameBangla: "সূরা আয-যুমার",      nameArabic: "الزمر",       nameEnglish: "Az-Zumar",        paraLabel: "২৩-২৪", startPage: 459),
        SurahInfo(id: 40,  nameBangla: "সূরা আল-মু'মিন",     nameArabic: "غافر",        nameEnglish: "Ghafir",          paraLabel: "২৪",    startPage: 468),
        SurahInfo(id: 41,  nameBangla: "সূরা হা-মীম সজদাহ্", nameArabic: "فصلت",        nameEnglish: "Fussilat",        paraLabel: "২৪-২৫", startPage: 478),
        SurahInfo(id: 42,  nameBangla: "সূরা আশ-শূরা",       nameArabic: "الشورى",      nameEnglish: "Ash-Shura",       paraLabel: "২৫",    startPage: 484),
        SurahInfo(id: 43,  nameBangla: "সূরা আয-যুখরুফ",     nameArabic: "الزخرف",      nameEnglish: "Az-Zukhruf",      paraLabel: "২৫",    startPage: 490),
        SurahInfo(id: 44,  nameBangla: "সূরা আদ-দুখান",      nameArabic: "الدخان",      nameEnglish: "Ad-Dukhan",       paraLabel: "২৫",    startPage: 496),
        SurahInfo(id: 45,  nameBangla: "সূরা আল-জাছিয়া",     nameArabic: "الجاثية",     nameEnglish: "Al-Jathiyah",     paraLabel: "২৫",    startPage: 499),
        SurahInfo(id: 46,  nameBangla: "সূরা আল-আহক্বাফ",    nameArabic: "الأحقاف",     nameEnglish: "Al-Ahqaf",        paraLabel: "২৬",    startPage: 503),
        SurahInfo(id: 47,  nameBangla: "সূরা মুহাম্মদ",      nameArabic: "محمد",        nameEnglish: "Muhammad",        paraLabel: "২৬",    startPage: 507),
        SurahInfo(id: 48,  nameBangla: "সূরা আল-ফাতহ্",      nameArabic: "الفتح",       nameEnglish: "Al-Fath",         paraLabel: "২৬",    startPage: 512),
        SurahInfo(id: 49,  nameBangla: "সূরা আল-হুজুরাত",    nameArabic: "الحجرات",     nameEnglish: "Al-Hujurat",      paraLabel: "২৬",    startPage: 516),
        SurahInfo(id: 50,  nameBangla: "সূরা ক্বাফ",         nameArabic: "ق",           nameEnglish: "Qaf",             paraLabel: "২৬",    startPage: 519),
        SurahInfo(id: 51,  nameBangla: "সূরা আয-যারিয়াত",    nameArabic: "الذاريات",    nameEnglish: "Adh-Dhariyat",    paraLabel: "২৬-২৭", startPage: 521),
        SurahInfo(id: 52,  nameBangla: "সূরা আত-তূর",        nameArabic: "الطور",       nameEnglish: "At-Tur",          paraLabel: "২৭",    startPage: 524),
        SurahInfo(id: 53,  nameBangla: "সূরা আন-নাজ্ম",      nameArabic: "النجم",       nameEnglish: "An-Najm",         paraLabel: "২৭",    startPage: 527),
        SurahInfo(id: 54,  nameBangla: "সূরা আল-কামার",      nameArabic: "القمر",       nameEnglish: "Al-Qamar",        paraLabel: "২৭",    startPage: 529),
        SurahInfo(id: 55,  nameBangla: "সূরা আর-রাহমান",     nameArabic: "الرحمن",      nameEnglish: "Ar-Rahman",       paraLabel: "২৭",    startPage: 532),
        SurahInfo(id: 56,  nameBangla: "সূরা আল-ওয়াকিয়াহ্",  nameArabic: "الواقعة",     nameEnglish: "Al-Waqi'ah",      paraLabel: "২৭",    startPage: 535),
        SurahInfo(id: 57,  nameBangla: "সূরা আল-হাদীদ",      nameArabic: "الحديد",      nameEnglish: "Al-Hadid",        paraLabel: "২৭",    startPage: 538),
        SurahInfo(id: 58,  nameBangla: "সূরা আল-মুজাদালাহ্", nameArabic: "المجادلة",    nameEnglish: "Al-Mujadila",     paraLabel: "২৮",    startPage: 543),
        SurahInfo(id: 59,  nameBangla: "সূরা আল-হাশর",       nameArabic: "الحشر",       nameEnglish: "Al-Hashr",        paraLabel: "২৮",    startPage: 546),
        SurahInfo(id: 60,  nameBangla: "সূরা মুমতাহিনাহ্",   nameArabic: "الممتحنة",    nameEnglish: "Al-Mumtahanah",   paraLabel: "২৮",    startPage: 550),
        SurahInfo(id: 61,  nameBangla: "সূরা আছ-ছফ",         nameArabic: "الصف",        nameEnglish: "As-Saff",         paraLabel: "২৮",    startPage: 552),
        SurahInfo(id: 62,  nameBangla: "সূরা আল-জুমু'আ",     nameArabic: "الجمعة",      nameEnglish: "Al-Jumu'ah",      paraLabel: "২৮",    startPage: 554),
        SurahInfo(id: 63,  nameBangla: "সূরা আল-মুনাফিকূন",  nameArabic: "المنافقون",   nameEnglish: "Al-Munafiqun",    paraLabel: "২৮",    startPage: 555),
        SurahInfo(id: 64,  nameBangla: "সূরা আত-তাগাবুন",    nameArabic: "التغابن",     nameEnglish: "At-Taghabun",     paraLabel: "২৮",    startPage: 557),
        SurahInfo(id: 65,  nameBangla: "সূরা আত-ত্বালাক",    nameArabic: "الطلاق",      nameEnglish: "At-Talaq",        paraLabel: "২৮",    startPage: 559),
        SurahInfo(id: 66,  nameBangla: "সূরা আত-তাহরীম",     nameArabic: "التحريم",     nameEnglish: "At-Tahrim",       paraLabel: "২৮",    startPage: 561),
        SurahInfo(id: 67,  nameBangla: "সূরা আল-মুল্ক",      nameArabic: "الملك",       nameEnglish: "Al-Mulk",         paraLabel: "২৯",    startPage: 562),
        SurahInfo(id: 68,  nameBangla: "সূরা আল-কলম",       nameArabic: "القلم",       nameEnglish: "Al-Qalam",        paraLabel: "২৯",    startPage: 565),
        SurahInfo(id: 69,  nameBangla: "সূরা আল-হাক্কাহ্",   nameArabic: "الحاقة",      nameEnglish: "Al-Haqqah",       paraLabel: "২৯",    startPage: 568),
        SurahInfo(id: 70,  nameBangla: "সূরা আল-মা'আরিজ",    nameArabic: "المعارج",     nameEnglish: "Al-Ma'arij",      paraLabel: "২৯",    startPage: 570),
        SurahInfo(id: 71,  nameBangla: "সূরা নূহ্",          nameArabic: "نوح",         nameEnglish: "Nuh",             paraLabel: "২৯",    startPage: 572),
        SurahInfo(id: 72,  nameBangla: "সূরা আল-জিন",        nameArabic: "الجن",        nameEnglish: "Al-Jinn",         paraLabel: "২৯",    startPage: 574),
        SurahInfo(id: 73,  nameBangla: "সূরা মুযযাম্মিল",    nameArabic: "المزمل",      nameEnglish: "Al-Muzzammil",    paraLabel: "২৯",    startPage: 577),
        SurahInfo(id: 74,  nameBangla: "সূরা মুদ্দাচ্ছির",   nameArabic: "المدثر",      nameEnglish: "Al-Muddaththir",  paraLabel: "২৯",    startPage: 579),
        SurahInfo(id: 75,  nameBangla: "সূরা আল-কিয়ামাহ্",   nameArabic: "القيامة",     nameEnglish: "Al-Qiyamah",      paraLabel: "২৯",    startPage: 581),
        SurahInfo(id: 76,  nameBangla: "সূরা আদ-দাহর",       nameArabic: "الإنسان",     nameEnglish: "Al-Insan",        paraLabel: "২৯",    startPage: 583),
        SurahInfo(id: 77,  nameBangla: "সূরা আল-মুরসালাত",   nameArabic: "المرسلات",    nameEnglish: "Al-Mursalat",     paraLabel: "২৯",    startPage: 585),
        SurahInfo(id: 78,  nameBangla: "সূরা আন-নাবা",       nameArabic: "النبأ",       nameEnglish: "An-Naba",         paraLabel: "৩০",    startPage: 587),
        SurahInfo(id: 79,  nameBangla: "সূরা আন-নাযি'আত",    nameArabic: "النازعات",    nameEnglish: "An-Nazi'at",      paraLabel: "৩০",    startPage: 588),
        SurahInfo(id: 80,  nameBangla: "সূরা আবাসা",         nameArabic: "عبس",         nameEnglish: "Abasa",           paraLabel: "৩০",    startPage: 590),
        SurahInfo(id: 81,  nameBangla: "সূরা আত-তাকভীর",     nameArabic: "التكوير",     nameEnglish: "At-Takwir",       paraLabel: "৩০",    startPage: 591),
        SurahInfo(id: 82,  nameBangla: "সূরা আল-ইনফিতার",    nameArabic: "الانفطار",    nameEnglish: "Al-Infitar",      paraLabel: "৩০",    startPage: 592),
        SurahInfo(id: 83,  nameBangla: "সূরা মুতাফফিফীন",    nameArabic: "المطففين",    nameEnglish: "Al-Mutaffifin",   paraLabel: "৩০",    startPage: 593),
        SurahInfo(id: 84,  nameBangla: "সূরা আল-ইনশিকাক",    nameArabic: "الانشقاق",    nameEnglish: "Al-Inshiqaq",     paraLabel: "৩০",    startPage: 595),
        SurahInfo(id: 85,  nameBangla: "সূরা আল-বুরূজ",      nameArabic: "البروج",      nameEnglish: "Al-Buruj",        paraLabel: "৩০",    startPage: 596),
        SurahInfo(id: 86,  nameBangla: "সূরা আত-ত্বারেক",    nameArabic: "الطارق",      nameEnglish: "At-Tariq",        paraLabel: "৩০",    startPage: 597),
        SurahInfo(id: 87,  nameBangla: "সূরা আল-আ'লা",       nameArabic: "الأعلى",      nameEnglish: "Al-A'la",         paraLabel: "৩০",    startPage: 598),
        SurahInfo(id: 88,  nameBangla: "সূরা আল-গাশিয়াহ্",   nameArabic: "الغاشية",     nameEnglish: "Al-Ghashiyah",    paraLabel: "৩০",    startPage: 598),
        SurahInfo(id: 89,  nameBangla: "সূরা আল-ফাজর",       nameArabic: "الفجر",       nameEnglish: "Al-Fajr",         paraLabel: "৩০",    startPage: 599),
        SurahInfo(id: 90,  nameBangla: "সূরা আল-বালাদ",      nameArabic: "البلد",       nameEnglish: "Al-Balad",        paraLabel: "৩০",    startPage: 601),
        SurahInfo(id: 91,  nameBangla: "সূরা আশ-শামছ",       nameArabic: "الشمس",       nameEnglish: "Ash-Shams",       paraLabel: "৩০",    startPage: 601),
        SurahInfo(id: 92,  nameBangla: "সূরা আল-লাইল",       nameArabic: "الليل",       nameEnglish: "Al-Layl",         paraLabel: "৩০",    startPage: 602),
        SurahInfo(id: 93,  nameBangla: "সূরা আদ-যোহা",       nameArabic: "الضحى",       nameEnglish: "Ad-Duha",         paraLabel: "৩০",    startPage: 603),
        SurahInfo(id: 94,  nameBangla: "সূরা আল-ইনশিরাহ্",   nameArabic: "الشرح",       nameEnglish: "Ash-Sharh",       paraLabel: "৩০",    startPage: 603),
        SurahInfo(id: 95,  nameBangla: "সূরা আত-ত্বীন",      nameArabic: "التين",       nameEnglish: "At-Tin",          paraLabel: "৩০",    startPage: 604),
        SurahInfo(id: 96,  nameBangla: "সূরা আল-আলাক্ব",     nameArabic: "العلق",       nameEnglish: "Al-Alaq",         paraLabel: "৩০",    startPage: 604),
        SurahInfo(id: 97,  nameBangla: "সূরা আল-ক্বাদর",     nameArabic: "القدر",       nameEnglish: "Al-Qadr",         paraLabel: "৩০",    startPage: 605),
        SurahInfo(id: 98,  nameBangla: "সূরা আল-বাইয়্যেনাহ্", nameArabic: "البينة",     nameEnglish: "Al-Bayyinah",     paraLabel: "৩০",    startPage: 605),
        SurahInfo(id: 99,  nameBangla: "সূরা আয-যিলযাল",     nameArabic: "الزلزلة",     nameEnglish: "Az-Zalzalah",     paraLabel: "৩০",    startPage: 606),
        SurahInfo(id: 100, nameBangla: "সূরা আল-আদীয়াত",     nameArabic: "العاديات",    nameEnglish: "Al-Adiyat",       paraLabel: "৩০",    startPage: 606),
        SurahInfo(id: 101, nameBangla: "সূরা আল-কারিয়াহ্",   nameArabic: "القارعة",     nameEnglish: "Al-Qari'ah",      paraLabel: "৩০",    startPage: 607),
        SurahInfo(id: 102, nameBangla: "সূরা আত-তাকাছুর",    nameArabic: "التكاثر",     nameEnglish: "At-Takathur",     paraLabel: "৩০",    startPage: 607),
        SurahInfo(id: 103, nameBangla: "সূরা আল-আছর",        nameArabic: "العصر",       nameEnglish: "Al-Asr",          paraLabel: "৩০",    startPage: 608),
        SurahInfo(id: 104, nameBangla: "সূরা আল-হুমাযাহ্",   nameArabic: "الهمزة",      nameEnglish: "Al-Humazah",      paraLabel: "৩০",    startPage: 608),
        SurahInfo(id: 105, nameBangla: "সূরা আল-ফীল",        nameArabic: "الفيل",       nameEnglish: "Al-Fil",          paraLabel: "৩০",    startPage: 608),
        SurahInfo(id: 106, nameBangla: "সূরা কুরাইশ",        nameArabic: "قريش",        nameEnglish: "Quraysh",         paraLabel: "৩০",    startPage: 609),
        SurahInfo(id: 107, nameBangla: "সূরা আল-মা'উন",      nameArabic: "الماعون",     nameEnglish: "Al-Ma'un",        paraLabel: "৩০",    startPage: 609),
        SurahInfo(id: 108, nameBangla: "সূরা আল-কাওছার",     nameArabic: "الكوثر",      nameEnglish: "Al-Kawthar",      paraLabel: "৩০",    startPage: 609),
        SurahInfo(id: 109, nameBangla: "সূরা আল-কাফিরূন",    nameArabic: "الكافرون",    nameEnglish: "Al-Kafirun",      paraLabel: "৩০",    startPage: 609),
        SurahInfo(id: 110, nameBangla: "সূরা আন-নাছর",       nameArabic: "النصر",       nameEnglish: "An-Nasr",         paraLabel: "৩০",    startPage: 610),
        SurahInfo(id: 111, nameBangla: "সূরা আল-লাহাব",      nameArabic: "المسد",       nameEnglish: "Al-Masad",        paraLabel: "৩০",    startPage: 610),
        SurahInfo(id: 112, nameBangla: "সূরা আল-ইখলাছ",      nameArabic: "الإخلاص",     nameEnglish: "Al-Ikhlas",       paraLabel: "৩০",    startPage: 610),
        SurahInfo(id: 113, nameBangla: "সূরা আল-ফালাক্ব",    nameArabic: "الفلق",       nameEnglish: "Al-Falaq",        paraLabel: "৩০",    startPage: 611),
        SurahInfo(id: 114, nameBangla: "সূরা আন-নাছ",        nameArabic: "الناس",       nameEnglish: "An-Nas",          paraLabel: "৩০",    startPage: 611)
    ]

    static func para(forPDFPage page: Int) -> ParaInfo? {
        paras.first { page >= $0.startPage && page <= $0.endPage }
    }

    static func pageWithinPara(forPDFPage page: Int) -> (para: ParaInfo, pageInPara: Int)? {
        guard let p = para(forPDFPage: page) else { return nil }
        return (p, page - p.startPage + 1)
    }

    static func surah(forPDFPage page: Int) -> SurahInfo? {
        guard page >= firstQuranPage && page <= lastQuranPage else { return nil }
        return surahs.last { $0.startPage <= page }
    }

    /// Returns the authentic RTL Mushaf two-page spread containing `page`.
    /// In this Emdadia Hafezi Quran:
    /// - Page 1 is the cover (shown alone on the left or centered).
    /// - Even pages (2, 4, 6, ..., 612) are RIGHT-hand pages.
    /// - Odd pages (3, 5, 7, ..., 613) are LEFT-hand pages.
    /// - Page 614 is the second index page (RIGHT-hand page).
    static func spread(containing page: Int, totalPages: Int = totalPDFPages) -> (rightPage: Int?, leftPage: Int?) {
        let p = max(1, min(totalPages, page))
        if p == 1 {
            return (rightPage: nil, leftPage: 1)
        }
        let right = (p % 2 == 0) ? p : (p - 1)
        let left = right + 1
        return (
            rightPage: right <= totalPages ? right : nil,
            leftPage: left <= totalPages ? left : nil
        )
    }

    /// Parses quick search strings such as:
    /// - "12 5", "12:5", "12/5", "১২ ৫", "পারা ১২ পৃষ্ঠা ৫", "p12 5" -> (para: 12, pageInPara: 5)
    /// - "250" or "২৫০" -> direct PDF page 250
    enum QuickJumpResult {
        case paraPage(para: ParaInfo, pageInPara: Int, pdfPage: Int)
        case directPage(pdfPage: Int)
    }

    static func parseQuickJump(_ input: String) -> QuickJumpResult? {
        let normalized = BengaliNumber.normalizeDigits(input)
        let numbers = normalized
            .components(separatedBy: CharacterSet.decimalDigits.inverted)
            .compactMap { Int($0) }

        if numbers.count >= 2 {
            let paraNum = numbers[0]
            let pageInPara = numbers[1]
            guard paraNum >= 1 && paraNum <= 30,
                  let para = paras.first(where: { $0.id == paraNum }) else {
                return nil
            }
            let clampedPage = max(1, min(para.pageCount, pageInPara))
            return .paraPage(para: para, pageInPara: clampedPage, pdfPage: para.pdfPage(forPageInPara: clampedPage))
        } else if numbers.count == 1 {
            let page = max(1, min(totalPDFPages, numbers[0]))
            return .directPage(pdfPage: page)
        }
        return nil
    }
}
