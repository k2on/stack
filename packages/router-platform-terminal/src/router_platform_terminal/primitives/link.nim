## link(to, child): a link is a button that sets the path shown, so this draws buttons, others as ui_platform_terminal
## does: one setting the path as its label, in the accent color, underlined while it's focused or under the
## pointer; in a list's rows (a sidebar's), as a row of it, its label in the text's color across the list's width,
## in reverse video for the path shown, its label underlined while it's focused or under the pointer. A right click
## offers to open it or copy its path.
import data, ui, ui_platform_terminal, router

proc node*(db: Db): Rule =
  ## The rule for buttons, with the router's state in the data.
  var button: Rule
  for r in ui_platform_terminal.rules:
    if r.kind == "button": button = r
  ("button", proc (view: View, ctx: Ctx, build: Build): Node =
    if view.textOf("selection") != toProp(location): return button.node(view, ctx, build)
    let path = view.textOf("value")
    let inList = ctx.list
    var inner = ctx
    if inList: inner.look = Look()  # a row's text is the text's color, not a link's
    let label = build(view.children[0], inner)
    let action = Action(kind: setValue, selection: toProp(location), value: path)
    let pad = if inList: 1 else: 0
    result = Node(flexW: inList)
    result.measure = proc (o: Offer): Size =
      let s = label.size(((if o.w < 0: -1 else: max(0, o.w - 2 * pad)), o.h))
      ((if inList and o.w >= 0: o.w else: s.w + 2 * pad), s.h)
    result.draw = proc (c: var Canvas, r: Rect) =
      label.draw(c, rect(r.x + pad, r.y, r.w - 2 * pad, r.h))
      if inList and path == ctx.selected: c.mark(r, {reverse})
      let i = c.hit(r, Hit(action: action, open: "Open", copy: @[("Copy path", path)]))
      if c.highlighted(i):
        let s = label.size((r.w - 2 * pad, r.h))
        c.mark(rect(r.x + pad, r.y, min(s.w, r.w - 2 * pad), r.h), {underline}))
