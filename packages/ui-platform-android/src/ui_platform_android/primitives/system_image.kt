// Symbols by their SF Symbols names, as Material's: an app's views name them as Apple does.
package dev.stack

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.PathFillType
import androidx.compose.ui.graphics.SolidColor
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.graphics.vector.addPathNodes
import androidx.compose.ui.unit.dp

/** Each symbol's Material Symbol, its path in a 24 by 24 box; or, for one Material hasn't (Apple's logo), the web's,
 *  in its own box. */
private val symbols = mapOf(
    "sidebar.left" to Triple(24f, 24f, "M3,18h18v-2H3v2zm0,-5h18v-2H3v2zm0,-7v2h18V6H3z"),  // menu
    "arrow.left" to Triple(24f, 24f, "M20,11H7.83l5.59,-5.59L12,4l-8,8 8,8 1.41,-1.41L7.83,13H20v-2z"),  // arrow_back
    "chevron.left" to Triple(24f, 24f, "M15.41,7.41L14,6l-6,6 6,6 1.41,-1.41L10.83,12z"),
    "chevron.right" to Triple(24f, 24f, "M10,6L8.59,7.41 13.17,12l-4.58,4.59L10,18l6,-6z"),
    "chevron.down" to Triple(24f, 24f, "M16.59,8.59L12,13.17 7.41,8.59 6,10l6,6 6,-6z"),  // expand_more
    "checkmark" to Triple(24f, 24f, "M9,16.17L4.83,12l-1.42,1.41L9,19 21,7l-1.41,-1.41z"),  // check
    "chevron.left.forwardslash.chevron.right" to Triple(24f, 24f,  // code
        "M9.4,16.6L4.8,12l4.6,-4.6L8,6l-6,6 6,6 1.4,-1.4zm5.2,0l4.6,-4.6 -4.6,-4.6L16,6l6,6 -6,6 -1.4,-1.4z"),
    "globe" to Triple(24f, 24f,  // language
        "M11.99,2C6.47,2 2,6.48 2,12s4.47,10 9.99,10C17.52,22 22,17.52 22,12S17.52,2 11.99,2zm6.93,6h-2.95c-0.32,-1.25 " +
        "-0.78,-2.45 -1.38,-3.56 1.84,0.63 3.37,1.91 4.33,3.56zM12,4.04c0.83,1.2 1.48,2.53 1.91,3.96h-3.82c0.43,-1.43 " +
        "1.08,-2.76 1.91,-3.96zM4.26,14C4.1,13.36 4,12.69 4,12s0.1,-1.36 0.26,-2h3.38c-0.08,0.66 -0.14,1.32 -0.14,2 0,0.68 " +
        "0.06,1.34 0.14,2L4.26,14zm0.82,2h2.95c0.32,1.25 0.78,2.45 1.38,3.56 -1.84,-0.63 -3.37,-1.9 -4.33,-3.56zm2.95,-8L5.08," +
        "8c0.96,-1.66 2.49,-2.93 4.33,-3.56C8.81,5.55 8.35,6.75 8.03,8zM12,19.96c-0.83,-1.2 -1.48,-2.53 -1.91,-3.96h3.82c" +
        "-0.43,1.43 -1.08,2.76 -1.91,3.96zM14.34,14L9.66,14c-0.09,-0.66 -0.16,-1.32 -0.16,-2 0,-0.68 0.07,-1.35 0.16,-2h4.68" +
        "c0.09,0.65 0.16,1.32 0.16,2 0,0.68 -0.07,1.34 -0.16,2zm0.25,5.56c0.6,-1.11 1.06,-2.31 1.38,-3.56h2.95c-0.96,1.65 " +
        "-2.49,2.93 -4.33,3.56zM16.36,14c0.08,-0.66 0.14,-1.32 0.14,-2 0,-0.68 -0.06,-1.34 -0.14,-2h3.38c0.16,0.64 0.26,1.31 " +
        "0.26,2s-0.1,1.36 -0.26,2h-3.38z"),
    "terminal" to Triple(24f, 24f,  // terminal
        "M20,4H4C2.89,4 2,4.9 2,6v12c0,1.1 0.89,2 2,2h16c1.1,0 2,-0.9 2,-2V6C22,4.9 21.11,4 20,4zM20,18H4V8h16V18z" +
        "M18,17h-6v-2h6V17zM7.5,17l-1.41,-1.41L8.67,13l-2.59,-2.59L7.5,9l4,4L7.5,17z"),
    "android" to Triple(24f, 24f,
        "M17.6,9.48l1.84,-3.18c0.16,-0.31 0.04,-0.69 -0.26,-0.85 -0.29,-0.15 -0.65,-0.06 -0.83,0.22l-1.88,3.24c-2.86,-1.21 " +
        "-6.08,-1.21 -8.94,0L5.65,5.67c-0.19,-0.29 -0.58,-0.38 -0.87,-0.2 -0.28,0.18 -0.37,0.54 -0.22,0.83L6.4,9.48C3.3," +
        "11.25 1.28,14.44 1,18h22c-0.28,-3.56 -2.3,-6.75 -5.4,-8.52zM7,15.25c-0.69,0 -1.25,-0.56 -1.25,-1.25s0.56,-1.25 " +
        "1.25,-1.25 1.25,0.56 1.25,1.25 -0.56,1.25 -1.25,1.25zm10,0c-0.69,0 -1.25,-0.56 -1.25,-1.25s0.56,-1.25 1.25,-1.25 " +
        "1.25,0.56 1.25,1.25 -0.56,1.25 -1.25,1.25z"),
    "apple.logo" to Triple(16f, 19f,
        "M8 5.5C6.8 5.5 5.9 4.9 4.6 4.9 2.6 4.9 1 6.6 1 9.4 1 13 3.4 17.6 5.3 17.6 6.3 17.6 6.8 17 8 17 9.2 17 9.6 17.6 " +
        "10.7 17.6 12.3 17.6 13.8 15.1 14.5 13.4 13.1 12.8 12.2 11.5 12.2 10 12.2 8.6 13 7.5 14.1 6.8 13.3 5.6 12 4.9 10.8 " +
        "4.9 9.7 4.9 9 5.5 8 5.5ZM8.2 4.2C8.2 2.6 9.4 1.2 11 1 11.1 2.7 9.8 4.1 8.2 4.2Z"),
)

private val drawn = mutableMapOf<String, ImageVector>()

/** The symbol with the SF Symbols name, as an ImageVector for an Icon; a name it doesn't know draws nothing. */
fun systemImage(name: String): ImageVector = drawn.getOrPut(name) {
    val (width, height, path) = symbols[name] ?: Triple(24f, 24f, "")
    ImageVector.Builder(name, defaultWidth = 24.dp * (width / maxOf(width, height)),
                        defaultHeight = 24.dp * (height / maxOf(width, height)),
                        viewportWidth = width, viewportHeight = height)
        .addPath(addPathNodes(path), pathFillType = PathFillType.EvenOdd, fill = SolidColor(Color.Black))
        .build()
}
