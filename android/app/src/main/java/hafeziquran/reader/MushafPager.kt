package hafeziquran.reader

import android.content.res.Configuration
import android.graphics.Bitmap
import androidx.compose.animation.core.AnimationState
import androidx.compose.animation.core.AnimationVector2D
import androidx.compose.animation.core.VectorConverter
import androidx.compose.animation.core.animateDecay
import androidx.compose.animation.core.exponentialDecay
import androidx.compose.foundation.Image
import androidx.compose.foundation.gestures.awaitEachGesture
import androidx.compose.foundation.gestures.awaitFirstDown
import androidx.compose.foundation.gestures.calculateCentroid
import androidx.compose.foundation.gestures.calculatePan
import androidx.compose.foundation.gestures.calculateZoom
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.displayCutout
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.requiredSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.pager.HorizontalPager
import androidx.compose.foundation.pager.PagerState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clipToBounds
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.ColorFilter
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.input.pointer.positionChanged
import androidx.compose.ui.input.pointer.util.VelocityTracker
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.Job
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlin.math.abs
import kotlin.math.roundToInt

private const val LARGEST_ZOOM = 4f

/**
 * Height of a page for its width on a phone held upright. The print is about 1.6; the screen is
 * longer, so the page is drawn about an eighth taller. More than that makes the script look stretched.
 */
private const val TALLEST = 1.82f
private const val SHORTEST_FILLED = 1.62f

/** Room above an upright page for its numbers in English digits. */
private val NUMBERS_HEIGHT = 24.dp

/** The pages, turned by swiping. Like in the printed mushaf, the next page lies to the left. */
@Composable
fun MushafPager(state: PagerState, images: PageImages, theme: PageTheme, onTap: () -> Unit, onError: () -> Unit) {
    CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
        HorizontalPager(state, Modifier.fillMaxSize(), reverseLayout = true, beyondViewportPageCount = 1, key = { it }) { index ->
            MushafPage(index + 1, state.settledPage == index, images, theme, onTap, onError)
        }
    }
}

@Composable
private fun MushafPage(number: Int, isCurrent: Boolean, images: PageImages, theme: PageTheme, onTap: () -> Unit, onError: () -> Unit) {
    // Upright, the page starts below the camera, which would cover the page number.
    val upright = LocalConfiguration.current.orientation == Configuration.ORIENTATION_PORTRAIT
    val area = if (upright) Modifier.windowInsetsPadding(WindowInsets.displayCutout) else Modifier
    BoxWithConstraints(area.fillMaxSize().clipToBounds(), Alignment.Center) {
        val screenWidth = constraints.maxWidth
        val screenHeight = constraints.maxHeight
        val density = LocalDensity.current
        val pageRoom = if (upright) screenHeight - 2 * with(density) { NUMBERS_HEIGHT.roundToPx() } else screenHeight
        val fillsScreen = pageRoom >= screenWidth * SHORTEST_FILLED
        val filledHeight = if (fillsScreen) minOf(pageRoom, (screenWidth * TALLEST).roundToInt()) else 0
        var image by remember(number, screenWidth, filledHeight) { mutableStateOf(images.cached(number, screenWidth, filledHeight)) }
        var zoomed by remember(number, screenWidth, filledHeight) { mutableStateOf<Bitmap?>(null) }
        LaunchedEffect(number, screenWidth, filledHeight) {
            try {
                image = images.image(number, screenWidth, filledHeight)
            } catch (e: CancellationException) {
                throw e
            } catch (e: Exception) {
                onError()
            }
        }
        val shown = image ?: return@BoxWithConstraints

        // Upright, the whole page is on the screen. Sideways it fills the width and is moved up and down.
        val ratio = shown.height.toFloat() / shown.width
        val width = if (screenWidth > screenHeight) screenWidth.toFloat() else minOf(screenWidth.toFloat(), pageRoom / ratio)
        val height = width * ratio

        val scope = rememberCoroutineScope()
        val topOfPage = Offset(0f, maxOf(0f, (height - screenHeight) / 2))
        var scale by remember(number, screenWidth, screenHeight) { mutableFloatStateOf(1f) }
        var offset by remember(number, screenWidth, screenHeight) { mutableStateOf(topOfPage) }
        var glide by remember { mutableStateOf<Job?>(null) }

        fun limit(at: Float) = Offset(maxOf(0f, (width * at - screenWidth) / 2), maxOf(0f, (height * at - screenHeight) / 2))
        fun Offset.within(limit: Offset) = Offset(x.coerceIn(-limit.x, limit.x), y.coerceIn(-limit.y, limit.y))

        LaunchedEffect(isCurrent) {
            if (!isCurrent) { scale = 1f; offset = topOfPage; zoomed = null }
        }
        // Zoomed in, the page is drawn again with more detail once the fingers rest.
        LaunchedEffect(scale > 1.2f) {
            if (scale <= 1.2f) return@LaunchedEffect
            delay(150)
            zoomed = runCatching { minOf(screenWidth * 2, 2400).let { images.image(number, it, filledHeight * it / screenWidth) } }.getOrNull()
        }

        Box(
            Modifier.fillMaxSize()
                .pointerInput(number, screenWidth, screenHeight) {
                    detectTapGestures(
                        onTap = { onTap() },
                        onDoubleTap = { tap ->
                            if (scale > 1f) { scale = 1f; offset = offset.within(limit(1f)) } else {
                                val from = tap - Offset(size.width / 2f, size.height / 2f)
                                scale = 2f; offset = ((offset - from) * 2f + from).within(limit(2f))
                            }
                        },
                    )
                }
                .pointerInput(number, screenWidth, screenHeight) {
                    awaitEachGesture {
                        awaitFirstDown(requireUnconsumed = false)
                        glide?.cancel()
                        val velocity = VelocityTracker()
                        var travelled = Offset.Zero
                        var moving = false // this page follows the finger; otherwise the pager turns pages
                        var decided = false
                        while (true) {
                            val event = awaitPointerEvent()
                            val fingers = event.changes.count { it.pressed }
                            if (fingers == 0) break
                            val pan = event.calculatePan()
                            if (fingers >= 2) {
                                moving = true; decided = true
                                velocity.resetTracking()
                                val center = Offset(size.width / 2f, size.height / 2f)
                                val fingersAt = event.calculateCentroid() - center
                                val newScale = (scale * event.calculateZoom()).coerceIn(1f, LARGEST_ZOOM)
                                val moved = (offset - fingersAt) * (newScale / scale) + fingersAt + pan
                                scale = newScale
                                offset = moved.within(limit(newScale))
                            } else {
                                travelled += pan
                                if (!decided && travelled.getDistance() > viewConfiguration.touchSlop) {
                                    decided = true
                                    val room = limit(scale)
                                    moving = if (abs(travelled.x) > abs(travelled.y)) {
                                        room.x > 0 && if (travelled.x > 0) offset.x < room.x - 1 else offset.x > -room.x + 1
                                    } else room.y > 0
                                }
                                if (moving) {
                                    event.changes.firstOrNull { it.pressed }?.let { velocity.addPosition(it.uptimeMillis, it.position) }
                                    offset = (offset + pan).within(limit(scale))
                                }
                            }
                            if (moving) event.changes.forEach { if (it.positionChanged()) it.consume() }
                        }
                        if (moving) {
                            val speed = velocity.calculateVelocity()
                            val room = limit(scale)
                            glide = scope.launch {
                                AnimationState(Offset.VectorConverter, offset, AnimationVector2D(speed.x, speed.y)).animateDecay(exponentialDecay(2f)) {
                                    offset = value.within(room)
                                    if (offset.x != value.x && offset.y != value.y) cancelAnimation()
                                }
                            }
                        }
                    }
                },
            Alignment.Center,
        ) {
            Image(
                (zoomed ?: shown).asImageBitmap(), LocalTexts.current.page(number),
                Modifier.requiredSize(with(density) { width.roundToInt().toDp() }, with(density) { height.roundToInt().toDp() })
                    .graphicsLayer {
                        scaleX = scale; scaleY = scale
                        translationX = offset.x; translationY = offset.y
                    },
                contentScale = ContentScale.FillBounds,
                colorFilter = ColorFilter.tint(theme.ink),
            )
        }
        if (upright && scale == 1f) with(density) {
            PageNumbers(number, theme, Modifier.align(Alignment.TopCenter).offset(y = ((screenHeight - height) / 2).toDp() - NUMBERS_HEIGHT).size(width.toDp(), NUMBERS_HEIGHT))
        }
    }
}

/** The numbers that are used when memorising: the para, and which page of it this is. In English digits, because the print has only Arabic ones. */
@Composable
private fun PageNumbers(number: Int, theme: PageTheme, modifier: Modifier) {
    val para = QuranData.para(number) ?: return
    // Not in sp: the line has a fixed place, so it must not grow with the phone's text size.
    val size = with(LocalDensity.current) { 16.dp.toSp() }
    Box(modifier, Alignment.Center) {
        Text("Para ${para.id}  ·  Page ${number - para.startPage + 1}", style = TextStyle(theme.ink.copy(alpha = 0.8f), size, FontWeight.Medium))
    }
}
