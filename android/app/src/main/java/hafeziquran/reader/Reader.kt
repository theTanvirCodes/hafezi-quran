package hafeziquran.reader

import android.content.Context
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.ui.graphics.Color

/** Ink and paper of the pages, the same as in the Mac app. */
enum class PageTheme(val code: String, val ink: Color, val paper: Color) {
    PAPER("paper", Color(0, 0, 0), Color(251, 246, 233)),
    WHITE("white", Color(0, 0, 0), Color(255, 255, 255)),
    NIGHT("night", Color(232, 226, 214), Color(30, 33, 38));

    val isDark get() = this == NIGHT
}

/** What the reader chose and where they are. Every change is saved at once. */
class Reader(context: Context) {
    private val saved = context.getSharedPreferences("reader", Context.MODE_PRIVATE)

    var page by mutableStateOf(saved.getInt("lastReadPage", QuranData.FIRST_PAGE).coerceIn(1, QuranData.TOTAL_PAGES))
        private set
    /** False until a page is read for the first time. */
    var hasRead by mutableStateOf(saved.contains("lastReadPage"))
        private set
    var theme by mutableStateOf(PageTheme.entries.find { it.code == saved.getString("readingTheme", null) } ?: PageTheme.PAPER)
        private set
    var texts by mutableStateOf(Texts(Language.entries.find { it.code == saved.getString("appLanguage", null) } ?: Language.BANGLA))
        private set
    var volumeKeys by mutableStateOf(saved.getBoolean("volumeKeys", true))
        private set

    /** Pages, newest bookmark first. */
    var bookmarks by mutableStateOf(saved.getString("bookmarks", "")!!.split(',').mapNotNull { it.toIntOrNull() }.filter { it in 1..QuranData.TOTAL_PAGES })
        private set

    fun moveTo(page: Int) { this.page = page; hasRead = true; saved.edit().putInt("lastReadPage", page).apply() }
    fun use(theme: PageTheme) { this.theme = theme; saved.edit().putString("readingTheme", theme.code).apply() }
    fun use(language: Language) { texts = Texts(language); saved.edit().putString("appLanguage", language.code).apply() }
    fun useVolumeKeys(on: Boolean) { volumeKeys = on; saved.edit().putBoolean("volumeKeys", on).apply() }

    fun toggleBookmark(page: Int) {
        bookmarks = if (page in bookmarks) bookmarks - page else listOf(page) + bookmarks
        saved.edit().putString("bookmarks", bookmarks.joinToString(",")).apply()
    }
}
