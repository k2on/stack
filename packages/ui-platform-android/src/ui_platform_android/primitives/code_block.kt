// A code block's code, colored by the core's highlighter.
package dev.stack

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.remember
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.withStyle

/** A kind's color, light and dark: constant, comment, definition, punctuation; none for plain text. After Tonsky's
 *  Alabaster, but comments red, as on the web and Apple. */
private val kinds = mapOf(
    1 to (0xff448c27 to 0xff95cb82), 2 to (0xffb3261e to 0xffff7b72),
    3 to (0xff325cc0 to 0xff71ade7), 4 to (0xff777777 to 0xff8b949e))

/** The code, its runs colored as the core's highlighter (ui's highlight, through core_highlight) finds them: each
 *  run its kind, a byte, its length, 4 bytes, least significant first, and its text. */
@Composable
fun highlighted(code: String, language: String): AnnotatedString {
    val dark = isSystemInDarkTheme()
    return remember(code, language, dark) {
        val runs = NimCore.highlight(code.toByteArray(), language)
        buildAnnotatedString {
            while (runs.remaining() >= 5) {
                val kind = runs.get().toInt()
                val n = runs.get().toInt() and 0xff or (runs.get().toInt() and 0xff shl 8) or
                    (runs.get().toInt() and 0xff shl 16) or (runs.get().toInt() and 0xff shl 24)
                val text = ByteArray(minOf(n, runs.remaining())).also { runs.get(it) }.toString(Charsets.UTF_8)
                val color = kinds[kind]
                if (color == null) append(text)
                else withStyle(SpanStyle(color = Color(if (dark) color.second else color.first))) { append(text) }
            }
        }
    }
}
