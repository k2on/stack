// A border on some of a view's edges, for .border.
package dev.stack

import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.unit.LayoutDirection

/** The edges of a view a border is on. */
enum class Edges { Top, Bottom, Leading, Trailing, Horizontal, Vertical }

/** A hairline on the edges, inside the view's bounds, in Material's outline variant color, as Modifier.border is on
 *  every edge. */
@Composable
fun Modifier.edgeBorder(edges: Edges): Modifier {
    val color = MaterialTheme.colorScheme.outlineVariant
    return drawBehind {
        val w = 1f  // a pixel
        val (left, right) = if (layoutDirection == LayoutDirection.Ltr) Edges.Leading to Edges.Trailing
                            else Edges.Trailing to Edges.Leading
        if (edges == Edges.Top || edges == Edges.Vertical) drawLine(color, Offset(0f, w / 2), Offset(size.width, w / 2), w)
        if (edges == Edges.Bottom || edges == Edges.Vertical)
            drawLine(color, Offset(0f, size.height - w / 2), Offset(size.width, size.height - w / 2), w)
        if (edges == left || edges == Edges.Horizontal) drawLine(color, Offset(w / 2, 0f), Offset(w / 2, size.height), w)
        if (edges == right || edges == Edges.Horizontal)
            drawLine(color, Offset(size.width - w / 2, 0f), Offset(size.width - w / 2, size.height), w)
    }
}
