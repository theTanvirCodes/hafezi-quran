package hafeziquran.reader

import android.content.Context
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.remember
import androidx.compose.runtime.staticCompositionLocalOf
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.Font
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.intl.LocaleList
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.sp

private val Green = Color(0xFF125C3D)
private val Gold = Color(0xFFDBB85C)

private fun colors(theme: PageTheme) = if (theme.isDark) darkColorScheme(
    primary = Gold, onPrimary = Color(0xFF2A2210), primaryContainer = Color(0xFF453A1C), onPrimaryContainer = Color(0xFFF3E3B5),
    background = theme.paper, onBackground = theme.ink, surface = Color(0xFF262A30), onSurface = theme.ink,
    surfaceVariant = Color(0xFF343941), onSurfaceVariant = Color(0xFFB4AFA5), outline = Color(0xFF7D7A73), outlineVariant = Color(0xFF3B4048),
    surfaceContainerHighest = Color(0xFF343941),
) else {
    val cream = theme == PageTheme.PAPER
    lightColorScheme(
        primary = Green, onPrimary = Color.White, primaryContainer = Color(0xFFD3E6DB), onPrimaryContainer = Color(0xFF0B3B27),
        background = theme.paper, onBackground = Color(0xFF23251F), surface = if (cream) Color(0xFFF3ECDA) else Color(0xFFF5F5F4), onSurface = Color(0xFF23251F),
        surfaceVariant = if (cream) Color(0xFFE7DFCA) else Color(0xFFE6E7E5), onSurfaceVariant = Color(0xFF5B5C52), outline = Color(0xFF8A8979),
        outlineVariant = if (cream) Color(0xFFDDD4BD) else Color(0xFFDCDDDA), surfaceContainerHighest = if (cream) Color(0xFFE7DFCA) else Color(0xFFE6E7E5),
    )
}

/** Purno for Bangla and Indopak Nastaleeq for Arabic letters. Null where the app was built without the font. */
class Fonts(context: Context) {
    private val files = context.assets.list("fonts").orEmpty()
    private val regular = files.find { it == "Purno-Regular.ttf" }
    private val bold = files.find { it == "Purno-Bold.ttf" }

    val bangla: FontFamily? = if (regular != null && bold != null) FontFamily(
        Font("fonts/$regular", context.assets, FontWeight.Normal), Font("fonts/$bold", context.assets, FontWeight.Bold),
    ) else null
    val arabic: FontFamily? = files.find { !it.startsWith("Purno") }?.let { FontFamily(Font("fonts/$it", context.assets)) }
}

val LocalTexts = staticCompositionLocalOf { Texts(Language.BANGLA) }
val LocalFonts = staticCompositionLocalOf<Fonts> { error("No fonts") }

@Composable
fun AppStyle(reader: Reader, content: @Composable () -> Unit) {
    val context = LocalContext.current
    val fonts = remember { Fonts(context.applicationContext) }
    val direction = if (reader.texts.language.isRightToLeft) LayoutDirection.Rtl else LayoutDirection.Ltr
    CompositionLocalProvider(LocalTexts provides reader.texts, LocalFonts provides fonts, LocalLayoutDirection provides direction) {
        MaterialTheme(colorScheme = colors(reader.theme), content = content)
    }
}

/** Text in the font of the chosen language. [size] is the size a Latin text would have. */
@Composable
fun Label(
    text: String, modifier: Modifier = Modifier, size: Int = 16, bold: Boolean = false, color: Color = Color.Unspecified,
    align: TextAlign? = null, maxLines: Int = Int.MAX_VALUE, language: Language = LocalTexts.current.language,
) {
    val fonts = LocalFonts.current
    val weight = if (bold) FontWeight.Bold else FontWeight.Normal
    when (language) {
        Language.ARABIC -> ArabicLabel(text, modifier, size, color, align, maxLines)
        else -> Text(
            text, modifier, color, textAlign = align, maxLines = maxLines, overflow = TextOverflow.Ellipsis,
            style = when (language) {
                // Purno is drawn small on its body, so it needs a larger size to look equal.
                Language.BANGLA -> TextStyle(fontSize = (if (fonts.bangla != null) size * 1.16f else size.toFloat()).sp, fontFamily = fonts.bangla, fontWeight = weight)
                Language.URDU -> TextStyle(fontSize = size.sp, fontWeight = weight, localeList = LocaleList("ur"))
                else -> TextStyle(fontSize = size.sp, fontWeight = weight)
            },
        )
    }
}

/**
 * Arabic text. The Quran font keeps its digits for verse numbers and draws them blank or in
 * circles, so it is used for the letters only.
 */
@Composable
fun ArabicLabel(text: String, modifier: Modifier = Modifier, size: Int = 16, color: Color = Color.Unspecified, align: TextAlign? = null, maxLines: Int = Int.MAX_VALUE) {
    val family = LocalFonts.current.arabic
    val styled = remember(text, family) {
        buildAnnotatedString {
            append(text)
            if (family != null) Regex("[\\p{L}\\p{M}]+").findAll(text).filter { Character.UnicodeBlock.of(it.value[0]) == Character.UnicodeBlock.ARABIC }
                .forEach { addStyle(SpanStyle(fontFamily = family), it.range.first, it.range.last + 1) }
        }
    }
    Text(styled, modifier, color, textAlign = align, maxLines = maxLines, overflow = TextOverflow.Ellipsis,
        style = TextStyle(fontSize = (if (family != null) size * 1.16f else size.toFloat()).sp, localeList = LocaleList("ar")))
}
