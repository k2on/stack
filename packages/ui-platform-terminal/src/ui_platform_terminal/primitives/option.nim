## option(value, label, systemImage): a picker draws its options (see picker); one alone is its symbol and label.
import ui
import ../[cells, layout, symbols]

proc shown*(option: View): string =
  ## What an option shows: its symbol, if the terminal draws it, and its label.
  let glyph = symbol(option.prop("systemImage"))
  (if glyph == "": "" else: glyph & " ") & option.prop("label")

proc node*(view: View, ctx: Ctx, build: Build): Node =
  let s = shown(view)
  leaf(proc (o: Offer): Size = (width(s), 1), proc (c: var Canvas, r: Rect) = c.put(r.x, r.y, s, ctx.look))
