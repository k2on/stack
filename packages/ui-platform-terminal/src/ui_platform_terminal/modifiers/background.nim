## .background(role, opacity): the view's cells in the role's background (see themes): the terminal's own for most,
## reverse video for a selection, a step of the grey ramp for a faint tint.
import std/strutils
import ui
import ../[layout, themes]

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node =
  let look = ctx.appearance.background(parseEnum[ColorRole](m.prop("color"), surface),
                                       parseIntOr(m.prop("opacity"), 100))
  result = Node(flexW: inner.flexW, flexH: inner.flexH, measure: proc (o: Offer): Size = inner.size(o))
  result.draw = proc (c: var Canvas, r: Rect) =
    c.paint(r, look)
    inner.draw(c, r)
