# হাফেজী কুরআন (Hafezi Quran)

এমদাদিয়া লাইব্রেরির ছাপা ৬১৪ পৃষ্ঠার হাফেজী কুরআন কম্পিউটারে বইয়ের মতো পড়ার অ্যাপ। কুরআনের PDF অ্যাপের সঙ্গেই আছে, আলাদা করে কিছু যোগ করতে হয় না। ফি সাবিলিল্লাহ, সবসময় বিনামূল্যে।

An app for reading the 614-page Hafezi Quran printed by Emdadia Library, like the printed book. The Quran comes with the app, so there is nothing to add. Free, always.

The Mac version is ready. Android, Windows and Linux versions are planned.

- Two facing pages, right to left, with a page curl you can drag
- Find a place by surah, para, para + page, or page number
- Bookmarks, and it reopens at the last page read
- Cream, white and night reading themes
- Interface in Bangla, English, Arabic and Urdu

## Download for Mac

[Download the latest version](https://github.com/theTanvirCodes/hafezi-quran/releases/latest) (`HafeziQuran-Mac.dmg`). Needs a Mac with Apple silicon (M1 or newer) and macOS 14 or later.

1. Open the file and drag the app onto the Applications folder in the window.
2. Open the app from Applications. The first time, macOS will block it, because the app is not registered with Apple. Close that message.
3. Go to System Settings → Privacy & Security, scroll down and click **Open Anyway**. This is needed only once.

ফাইলটা খুলে অ্যাপটা টেনে Applications ফোল্ডারে ছাড়ুন, তারপর সেখান থেকে চালান। প্রথমবার Mac অ্যাপটা আটকাবে, কারণ এটা Apple-এ নিবন্ধিত না। তখন System Settings → Privacy & Security-তে গিয়ে নিচে **Open Anyway** চাপুন। একবার করলেই হবে।

## Build for Mac

Needs a Mac with Apple silicon, macOS 14 or later, and the Xcode Command Line Tools.

```bash
./build_app.sh
```

This creates `HafeziQuran.app` with the Quran inside. To pack it for others, run `./make_dmg.sh` after it.

## Interface fonts

Their terms do not allow sharing the font files here. To build them in, put the `.ttf` files in `Resources/Fonts/`. Without them the app uses the system font.

- Bangla: [Purno](https://purno.app/font) by Bangladesh Computer Council, ICT Division. Keep "Purno" at the start of the file names.
- Arabic: [Indopak Nastaleeq](https://qul.tarteel.ai/resources/font/indopak-nastaleeq-font) by Ayman Siddiqui, [quranwbw.com](https://quranwbw.com)

## Contact

ভুল পেলে বা কোনো পরামর্শ থাকলে / For mistakes and suggestions: [work.tanvir13@gmail.com](mailto:work.tanvir13@gmail.com)
