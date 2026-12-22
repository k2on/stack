## .padding(edges, length): cells around the view, its points as columns at the sides and rows at the top and the
## bottom (see layout's cells), or SwiftUI's usual 16 points, 2 columns and a row.
import std/options
import ui
import ../layout

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node =
  let p = paddingProps(m)
  let length = p.length.get(16)
  let (across, down) = (cells(length), cells(length, vertical = true))
  var top, bottom, leading, trailing = 0
  if p.edges.isNone: (top, bottom, leading, trailing) = (down, down, across, across)
  else:
    case p.edges.get
    of Edges.horizontal: (leading, trailing) = (across, across)
    of Edges.vertical: (top, bottom) = (down, down)
    of Edges.top: top = down
    of Edges.bottom: bottom = down
    of Edges.leading: leading = across
    of Edges.trailing: trailing = across
  result = Node(flexW: inner.flexW, flexH: inner.flexH)
  result.measure = proc (o: Offer): Size =
    let s = inner.size(((if o.w < 0: -1 else: max(0, o.w - leading - trailing)),
                        if o.h < 0: -1 else: max(0, o.h - top - bottom)))
    (s.w + leading + trailing, s.h + top + bottom)
  result.draw = proc (c: var Canvas, r: Rect) =
    inner.draw(c, rect(r.x + leading, r.y + top, r.w - leading - trailing, r.h - top - bottom))
