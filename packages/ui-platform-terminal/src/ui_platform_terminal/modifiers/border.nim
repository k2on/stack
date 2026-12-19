## .border(edges): a line of box-drawing characters around the view, or on the edges it names, in the separator's
## color. A line can't be thinner than a cell, so unlike SwiftUI's, it takes a cell on each edge it is on.
import ui
import ../[layout, themes]

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node =
  let edges = m.enumOf("edges")
  let top = edges in ["", "top", "vertical"]
  let bottom = edges in ["", "bottom", "vertical"]
  let leading = edges in ["", "leading", "horizontal"]
  let trailing = edges in ["", "trailing", "horizontal"]
  let (t, b, l, tr) = (ord(top), ord(bottom), ord(leading), ord(trailing))
  let look = ctx.appearance.foreground(separator)
  result = Node(flexW: inner.flexW, flexH: inner.flexH)
  result.measure = proc (o: Offer): Size =
    let s = inner.size(((if o.w < 0: -1 else: max(0, o.w - l - tr)), if o.h < 0: -1 else: max(0, o.h - t - b)))
    (s.w + l + tr, s.h + t + b)
  result.draw = proc (c: var Canvas, r: Rect) =
    inner.draw(c, rect(r.x + l, r.y + t, r.w - l - tr, r.h - t - b))
    if r.w <= 0 or r.h <= 0: return
    var line = ""
    for _ in 0 ..< r.w: line.add "─"
    if top: c.put(r.x, r.y, line, look)
    if bottom: c.put(r.x, r.y + r.h - 1, line, look)
    for y in r.y ..< r.y + r.h:
      if leading: c.put(r.x, y, "│", look)
      if trailing: c.put(r.x + r.w - 1, y, "│", look)
    if top and leading: c.put(r.x, r.y, "┌", look)
    if top and trailing: c.put(r.x + r.w - 1, r.y, "┐", look)
    if bottom and leading: c.put(r.x, r.y + r.h - 1, "└", look)
    if bottom and trailing: c.put(r.x + r.w - 1, r.y + r.h - 1, "┘", look)
