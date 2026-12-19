## systemImage(systemName, label): the symbol as a character or two that read as it (see symbols), in the text's
## color; nothing for a name the terminal doesn't draw.
import ui
import ../[cells, layout, symbols]

proc node*(view: View, ctx: Ctx, build: Build): Node =
  let glyph = symbol(view.textOf("systemName"))
  leaf(proc (o: Offer): Size = (width(glyph), (if glyph == "": 0 else: 1)),
       proc (c: var Canvas, r: Rect) = c.put(r.x, r.y, glyph, ctx.look))
