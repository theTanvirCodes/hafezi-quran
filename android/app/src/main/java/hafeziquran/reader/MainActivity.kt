package hafeziquran.reader

import android.os.Build
import android.os.Bundle
import android.view.KeyEvent
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.annotation.DrawableRes
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.displayCutoutPadding
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.pager.rememberPagerState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.selection.selectable
import androidx.compose.foundation.selection.toggleable
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.SideEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.key
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat
import kotlinx.coroutines.launch

class MainActivity : ComponentActivity() {
    /** Turns a page; set only while a page is on show. */
    private var turnPage: ((forward: Boolean) -> Unit)? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        if (Build.VERSION.SDK_INT >= 29) window.isNavigationBarContrastEnforced = false // the bars bring their own colour
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        val reader = Reader(applicationContext)
        val images = PageImages(applicationContext)
        setContent { AppStyle(reader) { App(reader, images) } }
    }

    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        val forward = when (event.keyCode) {
            KeyEvent.KEYCODE_VOLUME_DOWN -> true
            KeyEvent.KEYCODE_VOLUME_UP -> false
            else -> return super.dispatchKeyEvent(event)
        }
        val turn = turnPage ?: return super.dispatchKeyEvent(event)
        if (event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0) turn(forward)
        return true
    }

    @Composable
    private fun App(reader: Reader, images: PageImages) {
        val pages = rememberPagerState(reader.page - 1) { QuranData.TOTAL_PAGES }
        val scope = rememberCoroutineScope()
        var atHome by rememberSaveable { mutableStateOf(true) }
        var asksToContinue by rememberSaveable { mutableStateOf(reader.hasRead) }
        var showsBars by rememberSaveable { mutableStateOf(false) }
        var index by rememberSaveable { mutableStateOf<IndexTab?>(null) }
        var showsSettings by rememberSaveable { mutableStateOf(false) }
        var failed by remember { mutableStateOf(false) }
        var attempt by remember { mutableIntStateOf(0) }

        fun read(page: Int) = scope.launch {
            pages.scrollToPage(page - 1)
            atHome = false; index = null; showsBars = false
        }
        LaunchedEffect(pages, atHome) { if (!atHome) snapshotFlow { pages.currentPage }.collect { reader.moveTo(it + 1) } }

        SideEffect {
            turnPage = if (!reader.volumeKeys || atHome || index != null || showsSettings) null else { forward ->
                val next = pages.targetPage + if (forward) 1 else -1
                if (next in 0 until QuranData.TOTAL_PAGES) scope.launch { pages.animateScrollToPage(next) }
            }
            val bars = WindowCompat.getInsetsController(window, window.decorView)
            bars.systemBarsBehavior = WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
            bars.isAppearanceLightStatusBars = !reader.theme.isDark
            bars.isAppearanceLightNavigationBars = !reader.theme.isDark
            if (showsBars || atHome || index != null) bars.show(WindowInsetsCompat.Type.systemBars()) else bars.hide(WindowInsetsCompat.Type.systemBars())
        }

        Box(Modifier.fillMaxSize().background(reader.theme.paper)) {
            if (failed) CannotOpen { failed = false; attempt++ } else key(attempt) {
                MushafPager(pages, images, reader.theme, onTap = { showsBars = !showsBars }, onError = { failed = true })
            }
            AnimatedVisibility(showsBars, Modifier.align(Alignment.TopCenter), fadeIn(), fadeOut()) {
                TopBar(reader, onHome = { atHome = true }, onSettings = { showsSettings = true })
            }
            AnimatedVisibility(showsBars, Modifier.align(Alignment.BottomCenter), fadeIn(), fadeOut()) {
                BottomBar { index = it }
            }
            BackHandler(!atHome) { atHome = true }
            if (atHome) HomeScreen(reader, onRead = { read(reader.page) }, onIndex = { index = it }, onSettings = { showsSettings = true })
            index?.let { tab ->
                BackHandler { index = null }
                IndexScreen(reader, tab, onTab = { index = it }, onClose = { index = null }, onOpen = { read(it) })
            }
            if (showsSettings) SettingsDialog(reader) { showsSettings = false }
            if (asksToContinue) ContinueDialog(reader, onYes = { asksToContinue = false; read(reader.page) }, onNo = { asksToContinue = false })
        }
    }
}

@Composable
private fun TopBar(reader: Reader, onHome: () -> Unit, onSettings: () -> Unit) {
    val texts = LocalTexts.current
    val colors = MaterialTheme.colorScheme
    val isMarked = reader.page in reader.bookmarks
    Column(Modifier.fillMaxWidth().background(colors.surface).statusBarsPadding().displayCutoutPadding()) {
        Row(Modifier.fillMaxWidth().padding(6.dp), verticalAlignment = Alignment.CenterVertically) {
            IconAction(R.drawable.ic_home, texts.home, onHome)
            Column(Modifier.weight(1f).padding(horizontal = 6.dp)) {
                Label(texts.title(reader.page), size = 17, bold = true, color = colors.onSurface, maxLines = 1)
                Label(texts.place(reader.page), size = 13, color = colors.onSurfaceVariant, maxLines = 1)
            }
            IconAction(if (isMarked) R.drawable.ic_bookmark_filled else R.drawable.ic_bookmark, if (isMarked) texts.removeBookmark else texts.addBookmark,
                tint = if (isMarked) colors.primary else colors.onSurface) { reader.toggleBookmark(reader.page) }
            IconAction(R.drawable.ic_settings, texts.settings, onSettings)
        }
        HorizontalDivider()
    }
}

@Composable
private fun BottomBar(onIndex: (IndexTab) -> Unit) {
    val texts = LocalTexts.current
    val colors = MaterialTheme.colorScheme
    Column(Modifier.fillMaxWidth().background(colors.surface).navigationBarsPadding()) {
        HorizontalDivider()
        Row(Modifier.fillMaxWidth()) {
            for (tab in IndexTab.entries) Column(
                Modifier.weight(1f).clickable(role = Role.Button) { onIndex(tab) }.padding(vertical = 9.dp),
                horizontalAlignment = Alignment.CenterHorizontally, verticalArrangement = Arrangement.spacedBy(2.dp),
            ) {
                Icon(painterResource(tab.icon), null, Modifier.size(24.dp), tint = colors.primary)
                Label(texts.label(tab), size = 13, color = colors.onSurface, maxLines = 1)
            }
        }
    }
}

@Composable
private fun SettingsDialog(reader: Reader, onClose: () -> Unit) = Dialog(onClose) {
    val texts = LocalTexts.current
    val colors = MaterialTheme.colorScheme
    Surface(shape = RoundedCornerShape(20.dp), color = colors.surface) {
        Column(Modifier.verticalScroll(rememberScrollState()).padding(20.dp)) {
            Heading(texts.theme)
            Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                for (theme in PageTheme.entries) Choice(theme == reader.theme, Modifier.weight(1f), { reader.use(theme) }) {
                    Label(when (theme) {
                        PageTheme.PAPER -> texts.themePaper
                        PageTheme.WHITE -> texts.themeWhite
                        PageTheme.NIGHT -> texts.themeNight
                    }, size = 14, maxLines = 1)
                }
            }
            Spacer(Modifier.height(22.dp))
            Heading(texts.languageTitle)
            for (row in Language.entries.chunked(2)) Row(Modifier.padding(bottom = 8.dp), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                for (language in row) Choice(language == texts.language, Modifier.weight(1f), { reader.use(language) }) {
                    Label(language.nativeName, size = 15, maxLines = 1, language = language)
                }
            }
            Spacer(Modifier.height(10.dp))
            Row(Modifier.toggleable(reader.volumeKeys, role = Role.Switch, onValueChange = reader::useVolumeKeys).padding(vertical = 6.dp), verticalAlignment = Alignment.CenterVertically) {
                Column(Modifier.weight(1f).padding(end = 12.dp)) {
                    Label(texts.volumeKeys, size = 15, color = colors.onSurface)
                    Label(texts.volumeKeysDetail, size = 13, color = colors.onSurfaceVariant)
                }
                Switch(reader.volumeKeys, null)
            }
            HorizontalDivider(Modifier.padding(vertical = 14.dp))
            Label(texts.print, size = 13, color = colors.onSurfaceVariant)
            Label(texts.printer, Modifier.padding(bottom = 10.dp), size = 14, color = colors.onSurface)
            Label(texts.fonts, size = 13, color = colors.onSurfaceVariant)
            Label("Purno: Bangladesh Computer Council, ICT Division (purno.app/font)\nIndopak Nastaleeq: Ayman Siddiqui (quranwbw.com)",
                size = 12, color = colors.onSurfaceVariant, language = Language.ENGLISH)
        }
    }
}

@Composable
private fun Heading(text: String) = Label(text, Modifier.padding(bottom = 10.dp), size = 15, bold = true, color = MaterialTheme.colorScheme.onSurface)

@Composable
private fun Choice(isSelected: Boolean, modifier: Modifier, onClick: () -> Unit, content: @Composable () -> Unit) {
    val colors = MaterialTheme.colorScheme
    Surface(modifier.clip(RoundedCornerShape(10.dp)).selectable(isSelected, role = Role.RadioButton, onClick = onClick),
        color = if (isSelected) colors.primary else colors.surfaceVariant, contentColor = if (isSelected) colors.onPrimary else colors.onSurface) {
        Box(Modifier.heightIn(min = 46.dp).padding(horizontal = 8.dp), Alignment.Center) { content() }
    }
}

@Composable
private fun CannotOpen(onRetry: () -> Unit) {
    val texts = LocalTexts.current
    Column(Modifier.fillMaxSize().padding(40.dp), Arrangement.spacedBy(20.dp, Alignment.CenterVertically), Alignment.CenterHorizontally) {
        Label(texts.cannotOpen, color = MaterialTheme.colorScheme.onBackground, align = TextAlign.Center)
        Button(onRetry) { Label(texts.tryAgain, bold = true) }
    }
}

@Composable
fun IconAction(@DrawableRes icon: Int, label: String, onClick: () -> Unit) = IconAction(icon, label, MaterialTheme.colorScheme.onBackground, onClick)

@Composable
fun IconAction(@DrawableRes icon: Int, label: String, tint: Color, onClick: () -> Unit) {
    IconButton(onClick) { Icon(painterResource(icon), label, Modifier.size(24.dp), tint) }
}
