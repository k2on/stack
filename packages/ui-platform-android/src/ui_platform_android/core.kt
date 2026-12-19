// The Compose shell's side of the core: the only Kotlin that touches the core (core.h, through core_jni.c) or its
// bytes.
package dev.stack

import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.compose.runtime.staticCompositionLocalOf
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer

/** The core's functions (core_jni.c). The Nim runtime starts as the library loads. */
object NimCore {
    init {
        System.loadLibrary("core")
    }

    /** Sends the core a message; what it asks the shell to do, its requests, valid until the next update. */
    @JvmStatic external fun update(msg: ByteArray): ByteBuffer

    /** The view model, valid until the next update. */
    @JvmStatic external fun view(): ByteBuffer

    /** The code's runs as ui's highlight finds them, valid until the next highlight. */
    @JvmStatic external fun highlight(code: ByteArray, language: String): ByteBuffer
}

/**
 * Reads the binary format (see data): varints, zigzag ints, length-prefixed UTF-8, lists, and models' fields in
 * order. It reads the core's bytes in place, copying only strings out.
 */
class Reader(private val bytes: ByteBuffer) {
    private fun byte(): Int = if (bytes.hasRemaining()) bytes.get().toInt() and 0xff else 0

    fun varint(): Long {
        var result = 0L
        var shift = 0
        while (shift < 64) {
            val b = byte()
            result = result or ((b and 0x7f).toLong() shl shift)
            if (b and 0x80 == 0) break
            shift += 7
        }
        return result
    }

    /** An int; ui's infinity, the largest, is Int.MAX_VALUE. */
    fun int(): Int {
        val z = varint()
        val i = (z ushr 1) xor -(z and 1)
        return if (i > Int.MAX_VALUE) Int.MAX_VALUE else if (i < Int.MIN_VALUE) Int.MIN_VALUE else i.toInt()
    }

    fun bool(): Boolean = byte() != 0

    fun string(): String {
        val n = minOf(varint(), bytes.remaining().toLong()).toInt()
        val text = ByteArray(n)
        bytes.get(text)
        return String(text, Charsets.UTF_8)
    }

    fun <T> list(item: () -> T): List<T> {
        val n = minOf(varint(), bytes.remaining().toLong()).toInt()
        return List(n) { item() }
    }
}

/** A message for the core: facts to record, each an entity, an attribute and a value (a String, a Long or a Boolean). */
class Msg(val facts: List<Triple<Long, String, Any>>) {
    operator fun plus(other: Msg) = Msg(facts + other.facts)

    /** The message in the binary format. */
    val bytes: ByteArray
        get() {
            val w = ByteArrayOutputStream()
            fun varint(x: Long) {
                var v = x
                while (v.toULong() >= 0x80u) {
                    w.write(((v and 0x7f) or 0x80).toInt())
                    v = v ushr 7
                }
                w.write(v.toInt())
            }
            fun string(s: String) {
                val b = s.toByteArray(Charsets.UTF_8)
                varint(b.size.toLong())
                w.write(b)
            }
            varint(facts.size.toLong())
            for ((entity, attribute, value) in facts) {
                varint(entity)
                string(attribute)
                when (value) {
                    is Boolean -> { w.write(2); w.write(if (value) 1 else 0) }
                    is Number -> { w.write(1); val i = value.toLong(); varint((i shl 1) xor (i shr 63)) }
                    else -> { w.write(0); string(value.toString()) }
                }
            }
            return w.toByteArray()
        }

    companion object {
        /** The message that sets an attribute of the app (entity 0). */
        fun set(attribute: String, value: String) = Msg(listOf(Triple(0L, attribute, value)))
    }
}

/** The core, as the shell sees it: the model to show, which changes when the core asks the shell to render. */
class Core {
    /** The view model; a new one equal to the last (data classes) changes nothing, so nothing is redrawn. */
    var model by mutableStateOf(view())
        private set

    /** The path shown, read on its own: what reads it (a sidebar's rows) is redrawn as the path changes, not as
     *  the rest of the model does. */
    val path: String by derivedStateOf { model.path }

    /** The app drawn dark, light or as the system is (system): the fact server's, for its screenshots. */
    var appearance by mutableStateOf("system")

    /** Sends the core a message, and does what it asks: each request, by its kind (render: show the view model). */
    fun update(msg: Msg) {
        val r = Reader(NimCore.update(msg.bytes))
        for (kind in r.list { r.string() }) {
            when (kind) {
                "render" -> model = view()
                else -> {}  // a request this shell doesn't know yet
            }
        }
    }

    /** Sets an attribute of the app; nothing for none (""). */
    fun set(attribute: String, value: String) {
        if (attribute.isNotEmpty()) update(Msg.set(attribute, value))
    }

    /** Shows the page at the path, and on a phone the page over the list (router's navigate). */
    fun navigate(path: String) = update(Msg.set("router/location", path) + Msg.set("router/compactColumn", "detail"))

    /** Shows a split view's sidebar: beside the page, or on a phone the list in its place. */
    fun showSidebar() = update(Msg.set("router/sidebarVisibility", "all") + Msg.set("router/compactColumn", "sidebar"))

    private fun view(): Model = Model(Reader(NimCore.view()))
}

/** The core, for every composable that sends it messages. */
val LocalCore = staticCompositionLocalOf<Core> { error("no core: draw the app in CoreView") }
