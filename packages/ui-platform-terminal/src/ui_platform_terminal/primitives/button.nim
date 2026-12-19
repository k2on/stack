## button(label, selection, value): its label in brackets, [ Label ], or with .buttonStyle(borderless) its label
## alone; in reverse video while it's focused or under the pointer, a borderless one underlined. Clicking it, or
## Enter or Space while it's focused, sets its selection to its value.
import std/options
import ui
import ../[cells, layout]

proc node*(view: View, ctx: Ctx, build: Build): Node =
  let borderless = ctx.buttonStyle == "borderless"
  let label = build(view.children[0], ctx)
  let pad = if borderless: 0 else: 2
  let p = buttonProps(view)
  let action = if p.selection.isNone: Action()
               else: Action(kind: setValue, selection: p.selection.get, value: p.value.get(""))
  result = Node(flexW: label.flexW, flexH: label.flexH)
  result.measure = proc (o: Offer): Size =
    let s = label.size(((if o.w < 0: -1 else: max(0, o.w - 2 * pad)), o.h))
    (s.w + 2 * pad, s.h)
  result.draw = proc (c: var Canvas, r: Rect) =
    if not borderless:
      c.put(r.x, r.y + (r.h - 1) div 2, "[", ctx.look)
      c.put(r.x + r.w - 1, r.y + (r.h - 1) div 2, "]", ctx.look)
    label.draw(c, rect(r.x + pad, r.y, r.w - 2 * pad, r.h))
    let i = c.hit(r, Hit(action: action))
    if c.highlighted(i): c.mark(r, if borderless: {underline} else: {reverse})
