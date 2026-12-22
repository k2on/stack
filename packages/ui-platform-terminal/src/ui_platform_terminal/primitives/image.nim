## image(source, label): a terminal draws no picture, so its room is a box, rounded, with its label in it, dim, as
## a browser shows one that didn't load: its label's width and three rows, or smaller to fit; with contentMode
## fill, all the room it's offered.
import std/options
import ui
import ../[cells, layout]

proc node*(view: View, ctx: Ctx, build: Build): Node =
  let p = imageProps(view)
  let label = p.label
  let fill = p.contentMode == some(ContentMode.fill)
  result = Node(flexW: fill, flexH: fill)
  result.measure = proc (o: Offer): Size =
    if fill: return (max(o.w, 0), max(o.h, 3))
    ((if o.w < 0: width(label) + 4 else: min(width(label) + 4, o.w)), 3)
  result.draw = proc (c: var Canvas, r: Rect) =
    if r.w < 2 or r.h < 2: return
    let line = Look(fg: ctx.look.fg, attrs: {dim})
    var top, bottom = ""
    for i in 0 ..< r.w - 2:
      top.add "─"
    c.put(r.x, r.y, "╭" & top & "╮", line)
    c.put(r.x, r.y + r.h - 1, "╰" & top & "╯", line)
    for y in r.y + 1 ..< r.y + r.h - 1:
      c.put(r.x, y, "│", line)
      c.put(r.x + r.w - 1, y, "│", line)
    let shown = wrap(label, r.w - 4)
    for i, l in shown:
      c.put(r.x + (r.w - width(l)) div 2, r.y + (r.h - shown.len) div 2 + i, l, line)
    discard c.hit(r, Hit(copy: @[("Copy label", label), ("Copy address", p.source)]))
