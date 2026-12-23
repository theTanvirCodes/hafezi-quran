package hafeziquran.reader

import androidx.annotation.DrawableRes
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.displayCutoutPadding
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.statusBarsPadding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.Button
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Surface
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.painterResource
import androidx.compose.ui.semantics.Role
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.window.Dialog

/** Where the app starts: back to the last page, or to any other place. */
@Composable
fun HomeScreen(reader: Reader, onRead: () -> Unit, onIndex: (IndexTab) -> Unit, onSettings: () -> Unit) {
    val texts = LocalTexts.current
    val colors = MaterialTheme.colorScheme
    Surface(Modifier.fillMaxSize(), color = colors.background) {
        Column(Modifier.verticalScroll(rememberScrollState()).statusBarsPadding().displayCutoutPadding().navigationBarsPadding()) {
            Column(Modifier.padding(start = 20.dp, end = 20.dp, top = 28.dp, bottom = 20.dp), Arrangement.spacedBy(2.dp)) {
                Label(texts.appTitle, size = 25, bold = true, color = colors.onBackground)
                Label(texts.printedBy, size = 14, color = colors.onSurfaceVariant)
            }
            Surface(onRead, Modifier.fillMaxWidth().padding(horizontal = 16.dp), shape = RoundedCornerShape(16.dp), color = colors.primary, contentColor = colors.onPrimary) {
                Column(Modifier.padding(horizontal = 20.dp, vertical = 18.dp), Arrangement.spacedBy(4.dp)) {
                    Label(if (reader.hasRead) texts.continueReading else texts.startReading, size = 14)
                    Label(texts.title(reader.page), size = 21, bold = true, maxLines = 1)
                    Label(texts.place(reader.page), size = 14, maxLines = 1)
                }
            }
            Column(Modifier.padding(vertical = 14.dp)) {
                for (tab in IndexTab.entries) {
                    HomeRow(tab.icon, texts.label(tab), texts.detail(tab, reader.bookmarks.size)) { onIndex(tab) }
                    HorizontalDivider(Modifier.padding(start = 64.dp, end = 20.dp))
                }
                HomeRow(R.drawable.ic_settings, texts.settings, texts.settingsDetail, onSettings)
            }
        }
    }
}

@Composable
private fun HomeRow(@DrawableRes icon: Int, title: String, detail: String, onClick: () -> Unit) {
    val colors = MaterialTheme.colorScheme
    Row(Modifier.fillMaxWidth().clickable(role = Role.Button, onClick = onClick).heightIn(min = 74.dp).padding(horizontal = 20.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
        Icon(painterResource(icon), null, Modifier.size(26.dp), tint = colors.primary)
        Column(Modifier.padding(start = 18.dp)) {
            Label(title, size = 18, bold = true, color = colors.onBackground, maxLines = 1)
            Label(detail, size = 13, color = colors.onSurfaceVariant, maxLines = 1)
        }
    }
}

/** Asked when the app opens and something was read before. */
@Composable
fun ContinueDialog(reader: Reader, onYes: () -> Unit, onNo: () -> Unit) = Dialog(onNo) {
    val texts = LocalTexts.current
    val colors = MaterialTheme.colorScheme
    Surface(shape = RoundedCornerShape(20.dp), color = colors.surface) {
        Column(Modifier.fillMaxWidth().padding(22.dp), Arrangement.spacedBy(4.dp), Alignment.CenterHorizontally) {
            Label(texts.continueQuestion, size = 18, bold = true, color = colors.onSurface, align = TextAlign.Center)
            Label(texts.title(reader.page), Modifier.padding(top = 10.dp), color = colors.primary, bold = true, align = TextAlign.Center)
            Label(texts.place(reader.page), size = 14, color = colors.onSurfaceVariant, align = TextAlign.Center)
            Row(Modifier.fillMaxWidth().padding(top = 18.dp), Arrangement.spacedBy(10.dp)) {
                OutlinedButton(onNo, Modifier.weight(1f).heightIn(min = 50.dp), shape = RoundedCornerShape(12.dp)) { Label(texts.no, bold = true, maxLines = 1) }
                Button(onYes, Modifier.weight(1.5f).heightIn(min = 50.dp), shape = RoundedCornerShape(12.dp)) { Label(texts.yesContinue, bold = true, maxLines = 1) }
            }
        }
    }
}
