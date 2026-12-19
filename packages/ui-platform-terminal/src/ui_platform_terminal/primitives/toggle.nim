## toggle(label, selection, value, on, off): a box, [x] while it's on, before its label; or, with
## .toggleStyle(button), its label in brackets, in reverse video while it's on. Clicking it, or Enter or Space while
## it's focused, sets its selection to off while it's on, else on ("true" and "false" unless it says).
import ui
import ../[cells, layout]

proc node*(view: View, ctx: Ctx, build: Build): Node =
  let on = if view.prop("on") == "": "true" else: view.prop("on")
  let off = if view.prop("off") == "": "false" else: view.prop("off")
  let isOn = view.prop("value") == on
  let asButton = ctx.toggleStyle == "button"
  let label = build(view.children[0], ctx)
  let action = if view.prop("selection") == "": Action()
               else: Action(kind: setValue, selection: view.prop("selection"), value: if isOn: off else: on)
  let (before, after) = if asButton: (2, 2) else: (4, 0)
  result = Node()
  result.measure = proc (o: Offer): Size =
    let s = label.size(((if o.w < 0: -1 else: max(0, o.w - before - after)), o.h))
    (s.w + before + after, max(s.h, 1))
  result.draw = proc (c: var Canvas, r: Rect) =
    let middle = r.y + (r.h - 1) div 2
    if asButton:
      c.put(r.x, middle, "[", ctx.look)
      c.put(r.x + r.w - 1, middle, "]", ctx.look)
    else:
      c.put(r.x, middle, if isOn: "[x]" else: "[ ]", ctx.look)
    label.draw(c, rect(r.x + before, r.y, r.w - before - after, r.h))
    if asButton and isOn: c.mark(r, {reverse})
    let i = c.hit(r, Hit(action: action))
    if c.highlighted(i): c.mark((if asButton: r else: rect(r.x, middle, 3, 1)), if asButton and isOn: {underline} else: {reverse})
