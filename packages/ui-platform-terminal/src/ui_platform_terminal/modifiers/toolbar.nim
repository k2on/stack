## .toolbar(items...): a bar over the view, as a Mac's title bar: the title of what it shows (navigationTitle),
## bold, at its leading end, its items at its trailing end, a line under it; the view under the bar takes the room
## it's given, as a window's does.
import std/strutils
import ui
import ../[cells, layout, themes]

proc bar*(name: string, items: seq[View], ctx: Ctx, build: Build): proc (c: var Canvas, r: Rect) =
  ## Draws a bar: the title, bold, at its leading end, the items at its trailing end, a line under them; a picker
  ## there shows its choice alone, as a Mac's and a phone's menu does.
  var nodes: seq[Node]
  var inBar = ctx
  inBar.bar = true
  for item in items: nodes.add build(item, inBar)
  let row = stack(nodes, vertical = false, spacing = 2)
  let line = ctx.appearance.foreground(separator)
  result = proc (c: var Canvas, r: Rect) =
    var heading = ctx.look
    heading.attrs.incl bold
    c.put(r.x + 1, r.y, name, heading)
    let s = row.size((-1, 1))
    row.draw(c, rect(r.x + r.w - s.w - 1, r.y, s.w, 1))
    c.put(r.x, r.y + 1, "─".repeat(r.w), line)

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node =
  let name = navigationTitle(view)
  let drawBar = bar(name, m.children, ctx, build)
  result = Node(flexW: true, flexH: true)
  result.measure = proc (o: Offer): Size =
    let s = inner.size((o.w, if o.h < 0: -1 else: max(0, o.h - 2)))
    ((if o.w < 0: max(s.w, width(name) + 2) else: o.w), if o.h < 0: s.h + 2 else: o.h)
  result.draw = proc (c: var Canvas, r: Rect) =
    drawBar(c, rect(r.x, r.y, r.w, 2))
    inner.draw(c, rect(r.x, r.y + 2, r.w, r.h - 2))
