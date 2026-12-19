## .padding(edges, length): cells around the view, its points as columns at the sides and rows at the top and the
## bottom (see layout's cells), or SwiftUI's usual 16 points, 2 columns and a row.
import ui
import ../layout

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node =
  let length = parseIntOr(m.prop("length"), 16)
  let (across, down) = (cells(length), cells(length, vertical = true))
  var top, bottom, leading, trailing = 0
  case m.prop("edges")
  of "horizontal": (leading, trailing) = (across, across)
  of "vertical": (top, bottom) = (down, down)
  of "top": top = down
  of "bottom": bottom = down
  of "leading": leading = across
  of "trailing": trailing = across
  else: (top, bottom, leading, trailing) = (down, down, across, across)
  result = Node(flexW: inner.flexW, flexH: inner.flexH)
  result.measure = proc (o: Offer): Size =
    let s = inner.size(((if o.w < 0: -1 else: max(0, o.w - leading - trailing)),
                        if o.h < 0: -1 else: max(0, o.h - top - bottom)))
    (s.w + leading + trailing, s.h + top + bottom)
  result.draw = proc (c: var Canvas, r: Rect) =
    inner.draw(c, rect(r.x + leading, r.y + top, r.w - leading - trailing, r.h - top - bottom))
