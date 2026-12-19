// Facts for the running app from outside it, in debug builds: to navigate it and change its state from a script or
// a terminal, as if someone had used it. Its requests are the protocol every platform's app takes, which a tool's
// side of is platform/protocol.nim; written into the debug build only (a release build's serveFacts does nothing).
//
//   adb forward tcp:8765 tcp:8765                                             the device's port on this computer
//   curl localhost:8765 -d '{"a": "router/location", "v": "/spacer"}'        one fact, of the app (entity 0)
//   curl localhost:8765 -d '[{"e": 0, "a": "docs/chosenTheme", "v": "mono"}]' several, as one message
//   curl localhost:8765                                                      the path shown
//   curl -o p.png localhost:8765/screenshot/example?scale=2 -d '...'        a screenshot of a view, after the facts
//                                                                            (its pixels to a dp in X-Scale)
//   curl -o p.png localhost:8765/screenshot                                  of the whole window
//   curl localhost:8765/appearance/dark                                      the app dark (or light, or system),
//                                                                            the system's own left as it is
//
// A screenshot is of a view with a test tag (Modifier.testTag, which .accessibilityIdentifier and .screenshot are),
// found in Compose's semantics as a test finds it, copied from the window (PixelCopy), so it needs no screen, at
// the device's density; it is taken once the images have loaded and two screenshots 0.1s apart are the same, as
// when an animation is over.
//
// It listens on the device's localhost only, on port 8765 or the intent's STACK_FACTS_PORT, and the app opens with
// the facts in its STACK_FACTS, if any, the same JSON.
package dev.stack

import android.app.Activity
import android.graphics.Bitmap
import android.graphics.Rect
import android.os.Handler
import android.os.Looper
import android.view.PixelCopy
import android.view.View
import android.view.ViewGroup
import androidx.compose.ui.platform.ViewRootForTest
import androidx.compose.ui.semantics.SemanticsActions
import androidx.compose.ui.semantics.SemanticsNode
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.delay
import kotlinx.coroutines.runBlocking
import kotlinx.coroutines.suspendCancellableCoroutine
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeoutOrNull
import org.json.JSONArray
import org.json.JSONObject
import org.json.JSONTokener
import java.io.ByteArrayOutputStream
import java.io.OutputStream
import java.net.InetAddress
import java.net.ServerSocket
import java.net.Socket
import java.net.URLDecoder
import kotlin.coroutines.resume
import kotlin.math.roundToInt

/** Starts the fact server, and applies the facts the app was started with, before anything is drawn: once, not again
 *  as the activity is recreated with the same core. */
fun Core.serveFacts(activity: Activity) {
    if (!FactServer.serves(this))
        activity.intent?.getStringExtra("STACK_FACTS")?.let { facts -> FactServer.message(facts)?.let { update(it) } }
    FactServer.start(this, activity, activity.intent?.getIntExtra("STACK_FACTS_PORT", 8765) ?: 8765)
}

/** What the fact server's screenshots need of the window: its views by test tag, its page's scrolling, its pixels. */
object Screenshots {
    /** The window's Compose content's semantics, every node, unmerged, as a test sees them. */
    private fun nodes(activity: Activity): List<SemanticsNode> {
        fun root(view: View): ViewRootForTest? {
            if (view is ViewRootForTest) return view
            if (view is ViewGroup) for (i in 0 until view.childCount) root(view.getChildAt(i))?.let { return it }
            return null
        }
        val all = mutableListOf<SemanticsNode>()
        fun walk(node: SemanticsNode) {
            all.add(node)
            node.children.forEach(::walk)
        }
        root(activity.window.decorView)?.let { walk(it.semanticsOwner.unmergedRootSemanticsNode) }
        return all
    }

    /** The view with the test tag: where it is in the window, in pixels, whether or not it's scrolled out of it. */
    private fun frame(activity: Activity, tag: String): Rect? =
        nodes(activity).firstOrNull { it.config.getOrNull(SemanticsProperties.TestTag) == tag }?.let {
            val at = it.positionInWindow
            Rect(at.x.roundToInt(), at.y.roundToInt(), at.x.roundToInt() + it.size.width, at.y.roundToInt() + it.size.height)
        }

    /** The page: the largest view that scrolls up and down (the page's, or a phone's list). */
    private fun page(activity: Activity): SemanticsNode? =
        nodes(activity).filter {
            it.config.getOrNull(SemanticsProperties.VerticalScrollAxisRange) != null &&
                it.config.getOrNull(SemanticsActions.ScrollBy) != null
        }.maxByOrNull { it.boundsInWindow.width * it.boundsInWindow.height }

    /** The page scrolled down by the dp, from its top, as a reader would, as far as it goes. */
    fun scroll(activity: Activity, dp: Float) {
        val page = page(activity) ?: return
        val range = page.config[SemanticsProperties.VerticalScrollAxisRange]
        val to = minOf(dp * activity.resources.displayMetrics.density, range.maxValue())
        page.config[SemanticsActions.ScrollBy].action?.invoke(0f, to - range.value())
    }

    /**
     * The view with the tag scrolled into the page's room, above or below it: down, its bottom a little above the
     * room's, or up, its top a little under the room's; its top first, if it's taller than the room. Whether it
     * scrolled.
     */
    fun reveal(activity: Activity, tag: String): Boolean {
        val frame = frame(activity, tag) ?: return false
        val page = page(activity) ?: return false
        val room = page.boundsInWindow
        val margin = 16 * activity.resources.displayMetrics.density
        val by = when {
            frame.top < room.top -> frame.top - room.top - margin
            frame.bottom > room.bottom -> minOf(frame.bottom - room.bottom + margin, frame.top - room.top - margin)
            else -> 0f
        }
        if (by != 0f) page.config[SemanticsActions.ScrollBy].action?.invoke(0f, by)
        return by != 0f
    }

    /** A screenshot of the view with the tag, or with none of the whole window, as PNG; null with no such view. */
    suspend fun screenshot(activity: Activity, tag: String): ByteArray? {
        val window = activity.window
        val whole = Rect(0, 0, window.decorView.width, window.decorView.height)
        val rect = if (tag.isEmpty()) whole else frame(activity, tag) ?: return null
        if (!rect.intersect(whole) || rect.isEmpty) return null
        val bitmap = Bitmap.createBitmap(rect.width(), rect.height(), Bitmap.Config.ARGB_8888)
        // none, if the window has gone before it's copied
        val result = withTimeoutOrNull(5000) {
            suspendCancellableCoroutine { done ->
                PixelCopy.request(window, rect, bitmap, { done.resume(it) }, Handler(Looper.getMainLooper()))
            }
        }
        if (result != PixelCopy.SUCCESS) return null
        return ByteArrayOutputStream().also { bitmap.compress(Bitmap.CompressFormat.PNG, 100, it) }.toByteArray()
    }
}

object FactServer {
    private var server: ServerSocket? = null
    // the activity's, the latest: one the system recreates (as for an app just installed) is answered for, not the
    // one it replaced
    @Volatile private var current: Pair<Core, Activity>? = null

    fun serves(core: Core): Boolean = current?.first === core

    fun start(core: Core, activity: Activity, port: Int) {
        current = core to activity
        if (server != null) return
        val socket = try {
            ServerSocket(port, 16, InetAddress.getByName("127.0.0.1")).apply { reuseAddress = true }
        } catch (e: Exception) {
            println("FactServer: can't listen on port $port: $e")
            return
        }
        server = socket
        println("FactServer: facts on http://localhost:$port")
        Thread {
            while (true) {
                val connection = try { socket.accept() } catch (e: Exception) { break }
                Thread { connection.use { runBlocking { current?.let { (core, activity) -> answer(it, core, activity) } } } }.start()
            }
        }.start()
    }

    /** Reads one HTTP request, then answers it. */
    private suspend fun answer(connection: Socket, core: Core, activity: Activity) {
        val input = connection.getInputStream()
        val head = StringBuilder()
        while (!head.endsWith("\r\n\r\n")) {
            val c = input.read()
            if (c < 0) return
            head.append(c.toChar())
        }
        val lines = head.split("\r\n")
        val length = lines.firstNotNullOfOrNull { line ->
            val parts = line.split(":", limit = 2)
            if (parts.size == 2 && parts[0].trim().lowercase() == "content-length") parts[1].trim().toIntOrNull() else null
        } ?: 0
        val body = ByteArray(length)
        var read = 0
        while (read < length) {
            val n = input.read(body, read, length - read)
            if (n < 0) break
            read += n
        }
        val out = connection.getOutputStream()
        val target = lines.first().split(" ").getOrElse(1) { "/" }
        val path = target.substringBefore("?")
        val query = target.substringAfter("?", "").split("&").filter { it.contains("=") }
            .associate { it.substringBefore("=") to URLDecoder.decode(it.substringAfter("="), "UTF-8") }
        // the facts, if any, then the path shown, or what's wrong with them
        if (length > 0) {
            val msg = message(String(body, Charsets.UTF_8))
                ?: return respond(out, "400 Bad Request", "expected a fact, {\"a\": attribute, \"v\": value}, or a list of them\n")
            withContext(Dispatchers.Main) { core.update(msg) }
        }
        val shown = withContext(Dispatchers.Main) { core.model.path } + "\n"
        when {
            // /appearance/<dark|light|system>: the app's own
            path.startsWith("/appearance/") -> {
                val name = path.removePrefix("/appearance/")
                if (name !in listOf("dark", "light", "system")) {
                    return respond(out, "400 Bad Request", "expected /appearance/dark, light or system\n")
                }
                withContext(Dispatchers.Main) { core.appearance = name }
                respond(out, "200 OK", shown)
            }
            // /screenshot/<tag>?scale=<n>: after the facts, a screenshot of the view; /screenshot, of the window;
            // &scroll=<dp>, the page scrolled down that far
            path == "/screenshot" || path.startsWith("/screenshot/") -> {
                val tag = path.removePrefix("/screenshot").trimStart('/')
                val png = withContext(Dispatchers.Main) {
                    query["scroll"]?.toFloatOrNull()?.let { Screenshots.scroll(activity, it) }
                    // a view scrolled into the window for its screenshot, the page put back at its top after
                    val revealed = tag.isNotEmpty() && Screenshots.reveal(activity, tag)
                    val image = settled(activity, tag)
                    if (revealed) Screenshots.scroll(activity, 0f)
                    image
                }
                val scale = activity.resources.displayMetrics.density.roundToInt()
                if (png == null) respond(out, "404 Not Found", if (tag.isEmpty()) "no window\n" else "no view $tag in a window\n")
                else respond(out, "200 OK", png, "image/png", listOf("X-Scale: $scale"))
            }
            else -> respond(out, "200 OK", shown)
        }
    }

    /** The screenshot once it's settled: the images loaded and two screenshots 0.1s apart the same, or what there
     *  is after 10s. */
    private suspend fun settled(activity: Activity, tag: String): ByteArray? {
        var last: ByteArray? = null
        repeat(100) {
            delay(100)
            val image = if (ImageLoading.count > 0) null else Screenshots.screenshot(activity, tag)
            if (image != null && last != null && image.contentEquals(last)) return image
            last = image
        }
        return last ?: Screenshots.screenshot(activity, tag)
    }

    /** The facts in a body, or in STACK_FACTS, as one message: a fact, {"a": attribute, "v": value}, or a list. */
    fun message(json: String): Msg? {
        val parsed = try { JSONTokener(json).nextValue() } catch (e: Exception) { return null }
        val items = when (parsed) {
            is JSONArray -> List(parsed.length()) { parsed.optJSONObject(it) ?: return null }
            is JSONObject -> listOf(parsed)
            else -> return null
        }
        return Msg(items.map { item ->
            val value: Any = when (val v = item.opt("v")) {
                is String, is Boolean -> v
                is Number -> v.toLong()
                else -> return null
            }
            Triple(item.optLong("e", 0), item.optString("a").ifEmpty { return null }, value)
        })
    }

    private fun respond(out: OutputStream, status: String, text: String) =
        respond(out, status, text.toByteArray(), "text/plain; charset=utf-8")

    private fun respond(out: OutputStream, status: String, body: ByteArray, type: String, headers: List<String> = listOf()) {
        out.write(("HTTP/1.1 $status\r\nContent-Type: $type\r\n" + headers.joinToString("") { "$it\r\n" } +
            "Content-Length: ${body.size}\r\nConnection: close\r\n\r\n").toByteArray())
        out.write(body)
        out.flush()
    }
}
