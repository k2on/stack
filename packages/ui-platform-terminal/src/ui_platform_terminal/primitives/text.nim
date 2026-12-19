## text(value): its words wrapped to the width it is offered, each line from the leading edge, as SwiftUI's Text,
## breaking at a line break too; bold in a title's style (largeTitle to headline), dim in a footnote's or a
## caption's, as a terminal has one size of text. A right click copies it.
import std/options
import ui
import ../[cells, layout]

proc node*(view: View, ctx: Ctx, build: Build): Node =
  let value = textProps(view).value
  var look = ctx.look
  let font = view.getModifier("font")
  if font.isSome:
    case fontProps(font.get).style
    of TextStyle.largeTitle, TextStyle.title, TextStyle.title2, TextStyle.title3, TextStyle.headline:
      look.attrs.incl bold
    of TextStyle.footnote, TextStyle.caption, TextStyle.caption2: look.attrs.incl dim
    else: discard
  leaf(proc (o: Offer): Size =
      let lines = wrap(value, o.w)
      var w = 0
      for line in lines: w = max(w, width(line))
      (w, lines.len),
    proc (c: var Canvas, r: Rect) =
      for i, line in wrap(value, r.w): c.put(r.x, r.y + i, line, look)
      discard c.hit(r, Hit(copy: @[("Copy text", value)])))
