## picker(label, selection, value, options): its label (unless .labelsHidden(), or in a toolbar), then, as a menu, the chosen
## option's label and ▾, which clicking (or Enter) opens: a list of the options over what is drawn, the chosen one
## marked, one clicked or chosen with the arrows and Enter setting its selection. With .pickerStyle(segmented), every
## option in a row, between │s, the chosen one in reverse video; with tabs, each one's symbol and label, the chosen
## one bold and underlined, the others dim, a line under them all. Either is no wider than its room: where its row
## is wider (a narrow screen), the part shown is the one with the chosen option. Their options are each clicked, or, focused,
## changed with the left and right arrows.
import std/options
import ui
import ../[cells, layout]
import option

proc node*(view: View, ctx: Ctx, build: Build): Node =
  let style = (let m = view.getModifier("pickerStyle"); if m.isSome: m.get.enumOf("style") else: "menu")
  let label = if view.getModifier("labelsHidden").isSome or ctx.bar: "" else: view.textOf("label")
  let selection = view.textOf("selection")
  var choices: seq[Choice]
  var chosen = ""
  for o in view.children:
    choices.add (shown(o), o.textOf("value"))
    if o.textOf("value") == view.textOf("value"): chosen = shown(o)
  let lead = if label == "": 0 else: width(label) + 1
  let tabs = style == "tabs"
  let gap = if tabs: 3 elif style == "segmented": 3 else: 0
  proc optionsWidth(): int =
    if style notin ["segmented", "tabs"]: return width(chosen) + 2
    for i, (shown, _) in choices: result += width(shown) + (if tabs: 0 else: 2) + (if i > 0: gap else: 0)
  proc size(o: Offer): Size =
    let w = lead + optionsWidth()
    ((if style in ["segmented", "tabs"] and o.w >= 0: min(w, o.w) else: w), (if tabs: 2 else: 1))
  leaf(size,
    proc (c: var Canvas, r: Rect) =
      if label != "": c.put(r.x, r.y, label, ctx.look)
      var x = r.x + lead
      if style notin ["segmented", "tabs"]:
        let at = rect(x, r.y, width(chosen) + 2, 1)
        c.put(x, r.y, chosen & " ▾", ctx.look)
        let i = c.hit(at, Hit(action: Action(kind: openMenu, selection: selection, value: view.textOf("value"),
                                             choices: choices)))
        if c.highlighted(i): c.mark(at, {reverse})
        return
      inc c.groups
      let clip = c.clip
      # scrolled so the chosen one is in its room, the rest clipped
      var at, ending = x
      for k, (shown, value) in choices:
        if k > 0: at += gap
        let w = width(shown) + (if tabs: 0 else: 2)
        if value == view.textOf("value"): ending = at + w
        at += w
      x -= max(0, ending - (r.x + r.w))
      c.clip = c.clip * r
      for k, (shown, value) in choices:
        if k > 0:
          if not tabs: c.put(x + 1, r.y, "│", Look(fg: ctx.look.fg, attrs: {dim}))
          x += gap
        let isChosen = value == view.textOf("value")
        let text = if tabs: shown else: " " & shown & " "
        let at = rect(x, r.y, width(text), 1) * c.clip
        var look = ctx.look
        if tabs: look.attrs.incl(if isChosen: {bold, underline} else: {dim})
        elif isChosen: look.attrs.incl reverse
        c.put(x, r.y, text, look)
        let i = c.hit(at, Hit(action: Action(kind: setValue, selection: selection, value: value), group: c.groups))
        if c.highlighted(i): c.mark(at, if tabs or not isChosen: {reverse} else: {underline})
        x += width(text)
      if tabs:
        var line = ""
        for _ in r.x + lead ..< min(x, r.x + r.w): line.add "─"
        c.put(r.x + lead, r.y + 1, line, Look(fg: ctx.look.fg, attrs: {dim}))
      c.clip = clip)
