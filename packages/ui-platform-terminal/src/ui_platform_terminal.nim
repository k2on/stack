## Draws views in a terminal's cells: each primitive and modifier is a file in ui_platform_terminal/primitives or
## ui_platform_terminal/modifiers, named as in ui, giving its node (see layout): how it is laid out and drawn. The
## terminal itself, a real one or xterm.js in a page, is io's, the one part that differs between them; the app
## around the views is the router's (router_platform_terminal).
import std/strutils
import ui
import ui_platform_terminal/[ansi, cells, input, io, layout, symbols, themes]
export ansi, cells, input, io, layout, symbols, themes

importFolder("ui_platform_terminal/primitives")
importFolder("ui_platform_terminal/modifiers")

let rules*: seq[Rule] = eachFile("ui_platform_terminal/primitives", (kind, file.node))
  ## How ui's primitives are drawn.

let modifiers*: seq[tuple[kind: string, inherit: Inherit, wrap: Wrap]] = eachFile("ui_platform_terminal/modifiers",
  (kind, Inherit(when compiles(file.inherit): file.inherit else: nil), Wrap(file.wrap)))
  ## How ui's modifiers apply: an inherited one to the view and everything inside it, through what it inherits
  ## (inherit), the others around the view's node (wrap).

proc build*(rules: seq[Rule], view: View, ctx: Ctx): Node =
  ## The node for a view, by the rule for its kind: its inherited modifiers given to it and what is inside it,
  ## then each modifier around it, in order, as SwiftUI applies them.
  var ctx = ctx
  for m in view.modifiers:
    for (kind, inherit, _) in modifiers:
      if kind == m.name and inherit != nil: inherit(m, ctx)
  let all = rules
  let inside: Build = proc (v: View, c: Ctx): Node = build(all, v, c)
  var found = false
  for r in rules:
    if r.kind == view.kind:
      result = r.node(view, ctx, inside)
      found = true
      break
  if not found: raise newException(ValueError, "no terminal drawing for " & view.kind)
  for m in view.modifiers:
    for (kind, _, wrap) in modifiers:
      if kind == m.name: result = wrap(m, result, ctx, inside, view)

proc draw*(rules: seq[Rule], view: View, c: var Canvas, appearance: Appearance) =
  ## The view on the whole canvas, as a window shows it: centered, or from the top, scrolled, where it is taller.
  let node = scrolling("window", build(rules, view, Ctx(appearance: appearance)), centered = true)
  node.draw(c, rect(0, 0, c.grid.width, c.grid.height))

proc textOf*(g: Grid): string =
  ## The grid as plain text, a line a row, without the spaces at their ends.
  var lines: seq[string]
  for y in 0 ..< g.height:
    var line = ""
    for x in 0 ..< g.width: line.add g[x, y].text
    lines.add line.strip(leading = false)
  while lines.len > 0 and lines[^1] == "": discard lines.pop
  lines.join("\n")

proc textOf*(rules: seq[Rule], view: View, width: int): string =
  ## The view as plain text, as a terminal draws it at its own size, up to width columns wide: what it shows.
  let node = build(rules, view, Ctx())
  let s = node.size((width, -1))
  var c = newCanvas(min(max(s.w, 1), width), min(max(s.h, 1), 200))
  node.draw(c, rect(0, 0, c.grid.width, c.grid.height))
  textOf(c.grid)
