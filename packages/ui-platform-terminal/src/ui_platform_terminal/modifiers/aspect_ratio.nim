## .aspectRatio(width, height): as large as fits its room at width:height, in cells twice as tall as they are wide,
## so 2:1 is four columns to a row; the view offered that size.
import ui
import ../layout

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node =
  let (w, h) = (max(parseIntOr(m.prop("width"), 1), 1), max(parseIntOr(m.prop("height"), 1), 1))
  proc fit(o: Offer): Size =
    # columns per row: 2 * w / h
    let wide = if o.w >= 0: o.w else: inner.size(o).w
    var rows = (wide * h + w) div (2 * w)
    if o.h >= 0 and rows > o.h: return ((o.h * 2 * w) div h, o.h)
    (wide, rows)
  result = Node(measure: fit)
  result.draw = proc (c: var Canvas, r: Rect) = inner.draw(c, r)
