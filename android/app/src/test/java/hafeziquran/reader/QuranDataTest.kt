package hafeziquran.reader

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class QuranDataTest {
    @Test fun parasCoverEveryPageFromBaqarahOnce() {
        assertEquals((1..30).toList(), QuranData.paras.map { it.id })
        assertEquals(QuranData.surahs[1].startPage, QuranData.paras.first().startPage)
        assertNull(QuranData.para(QuranData.FIRST_PAGE))
        for (para in QuranData.paras.take(28)) assertEquals(20, para.pageCount)
        assertEquals(QuranData.LAST_PAGE, QuranData.paras.last().endPage)
        QuranData.paras.zipWithNext { a, b -> assertEquals(a.endPage + 1, b.startPage) }
    }

    @Test fun surahsAreInOrderAndInsideTheirParas() {
        assertEquals((1..114).toList(), QuranData.surahs.map { it.id })
        QuranData.surahs.zipWithNext { a, b -> assertTrue(a.startPage <= b.startPage) }
        for (surah in QuranData.surahs.drop(1)) {
            val first = normalizeDigits(surah.paras).substringBefore('-').toInt()
            assertEquals(surah.english, first, QuranData.para(surah.startPage)!!.id)
        }
    }

    @Test fun findsPages() {
        assertEquals(236, QuranData.findPage("২৩৬"))
        assertEquals(227, QuranData.findPage("12 5"))
        assertEquals(227, QuranData.findPage("১২:৫"))
        assertEquals(227, QuranData.findPage("۱۲ ۵"))
        assertEquals(611, QuranData.findPage("30/25"))
        assertEquals(3, QuranData.findPage("1 1"))
        assertEquals(7, QuranData.findPage("1 5"))
        listOf("", "abc", "0", "613", "31 1", "1 21", "12 21", "0 5", "99999999999").forEach { assertNull(it, QuranData.findPage(it)) }
    }

    @Test fun namesPlaces() {
        val bangla = Texts(Language.BANGLA)
        assertEquals("সূরা আন-নিসা", bangla.title(79))
        assertEquals("পারা ৪ • পৃষ্ঠা ১৭/২০", bangla.place(79))
        assertEquals("খতমে কুরআন দোয়া", bangla.title(QuranData.TOTAL_PAGES))
        assertEquals("Surah Al-Mulk", Texts(Language.ENGLISH).title(563))
        assertEquals("الجزء ٢٩ • صفحة ١/٢٤", Texts(Language.ARABIC).place(563))
        for (language in Language.entries) for (page in 1..QuranData.TOTAL_PAGES) {
            assertTrue(Texts(language).title(page).isNotBlank())
            assertTrue(Texts(language).place(page).isNotBlank())
        }
    }
}
