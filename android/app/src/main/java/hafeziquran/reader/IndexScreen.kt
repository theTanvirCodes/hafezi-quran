package hafeziquran.reader

import androidx.annotation.DrawableRes
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.displayCutoutPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.LazyRow
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Tab
import androidx.compose.material3.TabRow
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

enum class IndexTab(@param:DrawableRes val icon: Int) {
    SURAH(R.drawable.ic_surah), PARA(R.drawable.ic_para), PAGE(R.drawable.ic_page), BOOKMARKS(R.drawable.ic_bookmark)
}

fun Texts.label(tab: IndexTab) = when (tab) {
    IndexTab.SURAH -> surah
    IndexTab.PARA -> para
    IndexTab.PAGE -> page
    IndexTab.BOOKMARKS -> bookmarks
}

/** Every way to find a place, over the whole screen. */
@Composable
fun IndexScreen(reader: Reader, tab: IndexTab, onTab: (IndexTab) -> Unit, onOpen: (Int) -> Unit, onClose: () -> Unit) {
    val texts = LocalTexts.current
    // A surface, so that touches do not reach the page behind.
    Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
        Column(Modifier.fillMaxSize().statusBarsPadding().displayCutoutPadding().navigationBarsPadding().imePadding()) {
            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                IconAction(R.drawable.ic_close, texts.close, onClose)
                TabRow(tab.ordinal, Modifier.weight(1f), containerColor = MaterialTheme.colorScheme.background, divider = {}) {
                    for (each in IndexTab.entries) Tab(each == tab, { onTab(each) }, Modifier.height(52.dp), unselectedContentColor = MaterialTheme.colorScheme.onSurfaceVariant) {
                        Label(texts.label(each), size = 14, bold = each == tab, maxLines = 1)
                    }
                }
            }
            HorizontalDivider()
            when (tab) {
                IndexTab.SURAH -> SurahList(reader.page, onOpen)
                IndexTab.PARA -> ParaList(reader.page, onOpen)
                IndexTab.PAGE -> PageFinder(reader.page, onOpen)
                IndexTab.BOOKMARKS -> BookmarkList(reader, onOpen)
            }
        }
    }
}

@Composable
private fun SurahList(page: Int, onOpen: (Int) -> Unit) {
    val texts = LocalTexts.current
    var search by rememberSaveable { mutableStateOf("") }
    val current = remember(page) { QuranData.surah(page) }
    val found = remember(search) {
        val words = search.trim()
        val latin = normalizeDigits(words)
        if (words.isEmpty()) QuranData.surahs else QuranData.surahs.filter {
            it.id.toString() == latin || it.bangla.contains(words) || it.english.contains(latin, ignoreCase = true) || it.arabic.contains(words)
        }
    }
    Column {
        OutlinedTextField(search, { search = it }, Modifier.fillMaxWidth().padding(horizontal = 16.dp, vertical = 10.dp), singleLine = true,
            placeholder = { Label(texts.searchSurah, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1) },
            textStyle = TextStyle(fontSize = 17.sp), shape = RoundedCornerShape(12.dp))
        if (found.isEmpty()) Message(texts.nothingFound)
        val state = rememberLazyListState(((current?.id ?: 1) - 3).coerceAtLeast(0))
        LazyColumn(state = state, contentPadding = PaddingValues(bottom = 16.dp)) {
            items(found, key = { it.id }) { surah ->
                PlaceRow(texts.n(surah.id), texts.name(surah), "${texts.paras(surah.paras)} • ${texts.page(surah.startPage)}", surah.arabic, surah == current) { onOpen(surah.startPage) }
            }
        }
    }
}

@Composable
private fun ParaList(page: Int, onOpen: (Int) -> Unit) {
    val texts = LocalTexts.current
    val current = QuranData.para(page)
    LazyColumn(state = rememberLazyListState(((current?.id ?: 1) - 3).coerceAtLeast(0)), contentPadding = PaddingValues(vertical = 8.dp)) {
        items(QuranData.paras, key = { it.id }) { para ->
            PlaceRow(texts.n(para.id), texts.name(para), texts.pages(para.startPage, para.endPage), para.arabic, para == current) { onOpen(para.startPage) }
        }
    }
}

@Composable
private fun PlaceRow(number: String, title: String, detail: String, arabic: String, isCurrent: Boolean, onClick: () -> Unit) {
    val colors = MaterialTheme.colorScheme
    val showsArabic = !LocalTexts.current.language.isRightToLeft
    Row(Modifier.fillMaxWidth().clickable(onClick = onClick).heightIn(min = 64.dp).padding(horizontal = 16.dp, vertical = 8.dp), verticalAlignment = Alignment.CenterVertically) {
        Box(Modifier.size(38.dp).clip(CircleShape).background(if (isCurrent) colors.primary else colors.surfaceVariant), Alignment.Center) {
            Label(number, size = 13, bold = true, color = if (isCurrent) colors.onPrimary else colors.onSurfaceVariant)
        }
        Column(Modifier.weight(1f).padding(horizontal = 14.dp)) {
            Label(title, size = 16, bold = isCurrent, color = colors.onBackground, maxLines = 1)
            Label(detail, size = 13, color = colors.onSurfaceVariant, maxLines = 1)
        }
        if (showsArabic) ArabicLabel(arabic, size = 18, color = colors.onBackground, maxLines = 1)
    }
}

@Composable
private fun PageFinder(page: Int, onOpen: (Int) -> Unit) {
    val texts = LocalTexts.current
    val colors = MaterialTheme.colorScheme
    var input by rememberSaveable { mutableStateOf("") }
    var paraId by rememberSaveable { mutableIntStateOf(QuranData.para(page)?.id ?: 1) }
    val target = QuranData.findPage(input)
    val para = QuranData.paras[paraId - 1]
    Column(Modifier.padding(top = 16.dp)) {
        Row(Modifier.padding(horizontal = 16.dp), verticalAlignment = Alignment.CenterVertically) {
            OutlinedTextField(input, { input = it.take(12) }, Modifier.weight(1f), singleLine = true,
                placeholder = { Label(texts.pageNumber, color = colors.onSurfaceVariant, maxLines = 1) },
                keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone, imeAction = ImeAction.Go),
                keyboardActions = KeyboardActions(onGo = { target?.let(onOpen) }),
                textStyle = TextStyle(fontSize = 19.sp), shape = RoundedCornerShape(12.dp))
            Button({ target?.let(onOpen) }, Modifier.padding(start = 12.dp).height(56.dp), enabled = target != null, shape = RoundedCornerShape(12.dp)) {
                Label(texts.go, bold = true)
            }
        }
        // Shows where the number leads before going there.
        val hint = when {
            target != null -> "${texts.title(target)} • ${texts.place(target)}"
            input.any { it.isDigit() } -> texts.noSuchPage
            else -> texts.pageHint
        }
        Label(hint, Modifier.padding(horizontal = 18.dp, vertical = 10.dp), size = 13, color = if (target != null) colors.primary else colors.onSurfaceVariant)

        HorizontalDivider(Modifier.padding(top = 6.dp))
        Label(texts.orChoose, Modifier.padding(start = 16.dp, end = 16.dp, top = 16.dp, bottom = 8.dp), size = 14, bold = true, color = colors.onBackground)
        LazyRow(state = rememberLazyListState((paraId - 2).coerceAtLeast(0)), contentPadding = PaddingValues(horizontal = 16.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            items(QuranData.paras, key = { it.id }) { each ->
                NumberCell(texts.para(each.id), each.id == paraId, Modifier.height(44.dp)) { paraId = each.id }
            }
        }
        LazyVerticalGrid(GridCells.Adaptive(58.dp), Modifier.padding(top = 12.dp), contentPadding = PaddingValues(start = 16.dp, end = 16.dp, bottom = 16.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
            items(para.pageCount) { index ->
                NumberCell(texts.n(index + 1), para.startPage + index == page, Modifier.height(50.dp)) { onOpen(para.startPage + index) }
            }
        }
    }
}

@Composable
private fun NumberCell(text: String, isSelected: Boolean, modifier: Modifier, onClick: () -> Unit) {
    val colors = MaterialTheme.colorScheme
    Box(modifier.clip(RoundedCornerShape(10.dp)).background(if (isSelected) colors.primary else colors.surfaceVariant).clickable(onClick = onClick).padding(horizontal = 14.dp), Alignment.Center) {
        Label(text, size = 15, bold = isSelected, color = if (isSelected) colors.onPrimary else colors.onBackground, maxLines = 1)
    }
}

@Composable
private fun BookmarkList(reader: Reader, onOpen: (Int) -> Unit) {
    val texts = LocalTexts.current
    val colors = MaterialTheme.colorScheme
    if (reader.bookmarks.isEmpty()) return Message(texts.noBookmarks)
    LazyColumn(contentPadding = PaddingValues(vertical = 8.dp)) {
        items(reader.bookmarks, key = { it }) { page ->
            Row(Modifier.fillMaxWidth().clickable { onOpen(page) }.padding(start = 20.dp, end = 6.dp, top = 8.dp, bottom = 8.dp), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Label(texts.title(page), color = colors.onBackground, maxLines = 1)
                    Label("${texts.place(page)} (${texts.mushafPage(page)})", size = 13, color = colors.onSurfaceVariant, maxLines = 1)
                }
                IconAction(R.drawable.ic_delete, texts.removeBookmark, tint = colors.onSurfaceVariant) { reader.toggleBookmark(page) }
            }
        }
    }
}

@Composable
private fun Message(text: String) {
    Box(Modifier.fillMaxWidth().padding(horizontal = 32.dp, vertical = 48.dp), Alignment.Center) {
        Label(text, Modifier.width(320.dp), color = MaterialTheme.colorScheme.onSurfaceVariant, align = TextAlign.Center)
    }
}
