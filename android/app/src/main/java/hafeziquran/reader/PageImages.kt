package hafeziquran.reader

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.pdf.PdfRenderer
import android.os.ParcelFileDescriptor
import android.util.LruCache
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import java.io.File
import java.nio.ByteBuffer
import kotlin.math.pow
import kotlin.math.roundToInt

/**
 * Draws the scanned pages. An image holds only how much ink lies on each dot, so changing the
 * page colour needs no new drawing and a page takes a quarter of the usual memory.
 */
class PageImages(private val context: Context) {
    private val lock = Mutex() // PdfRenderer allows one open page at a time
    private var pdf: PdfRenderer? = null
    private val cache = object : LruCache<Triple<Int, Int, Int>, Bitmap>(cacheBytes()) {
        override fun sizeOf(key: Triple<Int, Int, Int>, value: Bitmap) = value.byteCount
    }

    private fun cacheBytes() = (Runtime.getRuntime().maxMemory() / 6).coerceAtMost(48L shl 20).toInt()

    fun cached(page: Int, width: Int, height: Int): Bitmap? = cache[Triple(page, width, height)]

    /** The page as an image of this size; with [height] 0, as high as the print. Throws when the PDF cannot be opened. */
    suspend fun image(page: Int, width: Int, height: Int): Bitmap = cached(page, width, height) ?: withContext(Dispatchers.Default) {
        lock.withLock {
            cached(page, width, height) ?: draw(page, width, height).also { cache.put(Triple(page, width, height), it) }
        }
    }

    private fun draw(number: Int, width: Int, wantedHeight: Int): Bitmap = open().openPage(number - 1).use { page ->
        val isText = number in QuranData.FIRST_PAGE..QuranData.LAST_PAGE
        val side = if (isText) page.width * BLANK_SIDE else 0f
        val top = if (isText) page.height * BLANK_END else 0f
        val shownWidth = page.width - 2 * side
        val shownHeight = page.height - 2 * top
        val height = if (wantedHeight > 0) wantedHeight else (width * shownHeight / shownWidth).roundToInt()

        // Drawn at twice the size where memory allows, then averaged down: thin strokes stay smooth.
        val factor = if (width <= MAX_DOUBLED_WIDTH) 2 else 1
        val matrix = Matrix().apply { setTranslate(-side, -top); postScale(width * factor / shownWidth, height * factor / shownHeight) }
        val large = Bitmap.createBitmap(width * factor, height * factor, Bitmap.Config.ARGB_8888)
        try {
            large.eraseColor(Color.WHITE)
            page.render(large, null, matrix, PdfRenderer.Page.RENDER_MODE_FOR_DISPLAY)
            inkOf(large, width, height, factor)
        } finally {
            large.recycle()
        }
    }

    private fun inkOf(large: Bitmap, width: Int, height: Int, factor: Int): Bitmap {
        val result = Bitmap.createBitmap(width, height, Bitmap.Config.ALPHA_8)
        val stride = result.rowBytes
        val ink = ByteArray(stride * height)
        val row = IntArray(large.width * factor)
        val samples = factor * factor
        for (y in 0 until height) {
            large.getPixels(row, 0, large.width, 0, y * factor, large.width, factor)
            for (x in 0 until width) {
                var light = 0
                for (dy in 0 until factor) for (dx in 0 until factor) light += row[dy * large.width + x * factor + dx] and 0xFF
                ink[y * stride + x] = inkFor[light / samples]
            }
        }
        result.copyPixelsFromBuffer(ByteBuffer.wrap(ink))
        return result
    }

    private fun open(): PdfRenderer = pdf ?: run {
        val file = mushafFile()
        try {
            PdfRenderer(ParcelFileDescriptor.open(file, ParcelFileDescriptor.MODE_READ_ONLY)).also { pdf = it }
        } catch (e: Exception) {
            file.delete() // a damaged copy is made again next time
            throw e
        }
    }

    /** Android draws a PDF only from a file of its own, so the mushaf is copied out of the app once. */
    private fun mushafFile(): File {
        val folder = context.noBackupFilesDir
        val size = context.assets.openFd(ASSET).use { it.length }
        val file = File(folder, ASSET)
        if (file.length() == size) return file
        val incoming = File(folder, "$ASSET.new")
        context.assets.open(ASSET).use { from -> incoming.outputStream().use { from.copyTo(it) } }
        check(incoming.length() == size && incoming.renameTo(file)) { "The mushaf could not be copied" }
        return file
    }

    companion object {
        private const val ASSET = "HafeziQuran.pdf"
        private const val MAX_DOUBLED_WIDTH = 1200

        /** Blank edges that are left out to make the script larger. Every page of the text has at least 7% blank on the sides and 2.5% above and below (measured). */
        private const val BLANK_SIDE = 0.055f
        private const val BLANK_END = 0.021f

        /** Ink for each brightness. The slight curve keeps thin strokes dark after shrinking, as in the Mac app. */
        private val inkFor = ByteArray(256) { ((1 - it / 255.0).pow(0.8) * 255).roundToInt().toByte() }
    }
}
