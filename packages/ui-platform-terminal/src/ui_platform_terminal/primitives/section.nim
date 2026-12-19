## section(header, content): its header, bold and dim, a row below what is above it, over its views in a column
## from the leading edge, as a sidebar groups its rows (in line with their text).
import ui
import ../[cells, layout]

proc node*(view: View, ctx: Ctx, build: Build): Node =
  let header = view.textOf("header")
  let look = Look(fg: ctx.look.fg, bg: ctx.look.bg, attrs: ctx.look.attrs + {bold, dim})
  let indent = if ctx.list: 1 else: 0  # in a list, in line with its rows' text
  let head = leaf(proc (o: Offer): Size = (width(header) + indent, 2),
                  proc (c: var Canvas, r: Rect) = c.put(r.x + indent, r.y + 1, header, look))
  var kids = @[head]
  for child in view.children: kids.add build(child, ctx)
  stack(kids, vertical = true, alignment = -1)
