# হাফেজী কুরআন (Hafezi Quran for Mac)

এমদাদিয়া লাইব্রেরির ছাপা ৬১৪ পৃষ্ঠার হাফেজী কুরআন Mac-এ বইয়ের মতো পড়ার অ্যাপ। ফি সাবিলিল্লাহ, সবসময় বিনামূল্যে।

A Mac app for reading the 614-page Hafezi Quran printed by Emdadia Library, like the printed book. Free, always.

- Two facing pages, right to left, with a page curl you can drag
- Find a place by surah, para, para + page, or page number
- Bookmarks, and it reopens at the last page read
- Cream, white and night reading themes
- Interface in Bangla, English, Arabic and Urdu

## Build

Needs a Mac with Apple silicon, macOS 14 or later, and the Xcode Command Line Tools.

```bash
./build_app.sh
```

This creates `HafeziQuran.app`.

## Not in this repository

**The Quran PDF.** Without it the app asks you to choose the PDF once and keeps its own copy. To build it in, save it as `Resources/HafeziQuran.pdf` first.

**The interface fonts.** Their terms do not allow sharing the font files here. To build them in, put the `.ttf` files in `Resources/Fonts/`. Without them the app uses the system font.

- Bangla: [Purno](https://purno.app/font) by Bangladesh Computer Council, ICT Division. Keep "Purno" at the start of the file names.
- Arabic: [Indopak Nastaleeq](https://qul.tarteel.ai/resources/font/indopak-nastaleeq-font) by Ayman Siddiqui, [quranwbw.com](https://quranwbw.com)
