package hafeziquran.reader

import android.app.Activity
import android.app.Instrumentation
import android.graphics.Bitmap
import android.os.Bundle
import android.os.SystemClock
import android.view.InputDevice
import android.view.MotionEvent
import java.io.File

/**
 * Debug builds only: works the app's own screen from a list of steps and takes pictures.
 * adb shell am instrument -w -e steps "tap,540,1200;shot,a" hafeziquran.reader/.ScreenDriver
 */
class ScreenDriver : Instrumentation() {
    private lateinit var steps: String

    override fun onCreate(arguments: Bundle) { super.onCreate(arguments); steps = arguments.getString("steps").orEmpty(); start() }

    override fun onStart() {
        val report = Bundle()
        try {
            // Some phones do not let an app open itself from the background, so adb opens it: am start -n hafeziquran.reader/.MainActivity
            val activity = checkNotNull(addMonitor(MainActivity::class.java.name, null, false).waitForActivityWithTimeout(15_000)) { "The app was not opened" }
            SystemClock.sleep(1500)
            for (step in steps.split(';')) run(activity, step.split(','))
            report.putString("result", "done")
        } catch (e: Throwable) { report.putString("result", e.stackTraceToString()) }
        finish(Activity.RESULT_OK, report)
    }

    private fun run(activity: Activity, step: List<String>) {
        fun f(i: Int) = step[i].toFloat()
        when (step[0]) {
            "wait" -> SystemClock.sleep(step[1].toLong())
            "tap" -> { fingers(60) { listOf(f(1) to f(2)) }; SystemClock.sleep(700) }
            "double" -> { fingers(40) { listOf(f(1) to f(2)) }; SystemClock.sleep(60); fingers(40) { listOf(f(1) to f(2)) }; SystemClock.sleep(900) }
            "drag" -> { fingers(step[5].toLong()) { t -> listOf(f(1) + (f(3) - f(1)) * t to f(2) + (f(4) - f(2)) * t) }; SystemClock.sleep(900) }
            // pinch,centreX,centreY,from,to: two fingers side by side, that far apart
            "pinch" -> { fingers(400) { t -> val half = (f(3) + (f(4) - f(3)) * t) / 2; listOf(f(1) - half to f(2), f(1) + half to f(2)) }; SystemClock.sleep(900) }
            "key" -> { sendKeyDownUpSync(step[1].toInt()); SystemClock.sleep(900) }
            "text" -> { sendStringSync(step[1]); SystemClock.sleep(500) }
            "turn" -> { runOnMainSync { activity.requestedOrientation = step[1].toInt() }; SystemClock.sleep(1800) }
            "shot" -> File(targetContext.cacheDir, "${step[1]}.png").outputStream().use { uiAutomation.takeScreenshot().compress(Bitmap.CompressFormat.PNG, 100, it) }
        }
    }

    private fun fingers(millis: Long, at: (Float) -> List<Pair<Float, Float>>) {
        val start = SystemClock.uptimeMillis()
        fun send(action: Int, places: List<Pair<Float, Float>>) {
            val ids = Array(places.size) { i -> MotionEvent.PointerProperties().apply { id = i; toolType = MotionEvent.TOOL_TYPE_FINGER } }
            val spots = Array(places.size) { i -> MotionEvent.PointerCoords().apply { x = places[i].first; y = places[i].second; pressure = 1f; size = 1f } }
            val event = MotionEvent.obtain(start, SystemClock.uptimeMillis(), action, places.size, ids, spots, 0, 0, 1f, 1f, 0, 0, InputDevice.SOURCE_TOUCHSCREEN, 0)
            sendPointerSync(event); event.recycle()
        }
        val first = at(0f)
        send(MotionEvent.ACTION_DOWN, first.take(1))
        if (first.size > 1) send(MotionEvent.ACTION_POINTER_DOWN or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), first)
        while (true) {
            val t = (SystemClock.uptimeMillis() - start).toFloat() / millis
            if (t >= 1f) break
            send(MotionEvent.ACTION_MOVE, at(t)); SystemClock.sleep(8)
        }
        val last = at(1f)
        if (last.size > 1) send(MotionEvent.ACTION_POINTER_UP or (1 shl MotionEvent.ACTION_POINTER_INDEX_SHIFT), last)
        send(MotionEvent.ACTION_UP, last.take(1))
    }
}
