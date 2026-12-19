## The router in a terminal: the app's shell, over the app's core (data's), as the web's single-page app is: it sends
## the core what the reader does, as messages, and does what the core asks, its requests (render: the page the data
## names drawn again). It draws that page in the layout (see ui_platform_terminal), sending the terminal what changed, and
## turns what the reader does into messages: links set the path shown (router's navigate), buttons, toggles and
## pickers what they name. The terminal is io's (a real one, or xterm.js in a page); this is the same on each.
##
## The keyboard: Tab and Shift-Tab move the focus through the controls, Enter or Space works the focused one; in a
## sidebar the arrows go up and down its rows, showing each page, and in a picker's options left and right; else
## they, Page Up and Page Down, Home and End scroll the page. Ctrl-B collapses the sidebar or shows it, Escape goes
## back to the list on a narrow screen, Alt-Left and Alt-Right back and forward through the paths shown, and q or
## Ctrl-C quits.
##
## The mouse: a left click works what is under it, and focuses it (the focus drawn once the keyboard moves it, as a
## browser draws it); a right click opens a menu of what can be done with it (open a link, copy a link's path, a
## text's words, a code block's code) or a picker's options; the wheel scrolls what is under the pointer, the
## sidebar or the page; and what is under the pointer is drawn so.
##
## Natively, with --dump, it draws the app once and prints it, for tests and tools: --dump[:<cols>x<rows>]
## [--facts:<JSON>] [--dark] [--ansi], the facts as a tool sends them (see platform/protocol).
import std/[json, strutils]
import data, ui, ui_platform_terminal, router
import router_platform_terminal/primitives/split_view
when defined(js):
  import ui_platform_terminal/io/browser
else:
  import std/os
  import ui_platform_terminal/io/posix
export compactWidth

importFolder("router_platform_terminal/primitives")

proc rules*(db: Db): seq[Rule] =
  ## How ui's primitives and the router's are drawn, with the router's state in the data: the router's first, as
  ## a link is a button of its own.
  eachFile("router_platform_terminal/primitives", file.node(db)) & ui_platform_terminal.rules

proc screen*(router: Router, db: Db): View =
  ## The page the data names (drawn: the one at its path, unless it names another), in the layout.
  for page in router.pages:
    if page.path == drawn(db): return router.show(page, db)
  text("No page at " & drawn(db))

proc factsMsg*(json: string): Msg =
  ## Facts as a tool sends them, a list of {"a": attribute, "v": value} or one, as a message.
  let parsed = parseJson(json)
  for f in (if parsed.kind == JArray: parsed.getElems else: @[parsed]):
    let v = f["v"]
    let value = case v.kind
      of JBool: value(v.getBool)
      of JInt: value(int64(v.getInt))
      else: value(v.getStr)
    result.facts.add datom(Entity(f{"e"}.getInt(0)), f["a"].getStr, value)

type Screen = object
  ## The terminal's view model: the page the data names, and the router's state its layout reads from the data
  ## (the path shown, the page drawn, the columns shown, a narrow screen's column), so a change to any is a render.
  view: View
  path, drawn, columns, compact: string

proc screen(router: Router): proc (db: Db): Screen =
  ## The core's view.
  result = proc (db: Db): Screen =
    Screen(view: screen(router, db), path: current(db), drawn: drawn(db), columns: columns(db), compact: compact(db))

proc draw*(router: Router, db: Db, cols, rows: int, dark = false): Canvas =
  ## The app as the data has it, on a screen of that size.
  result = newCanvas(cols, rows)
  draw(rules(db), screen(router, db), result, Appearance(dark: dark))

type
  MenuItem = object
    label: string
    action: Action  ## what it does
    copy: string    ## or the text it copies
  Menu = object
    items: seq[MenuItem]
    x, y: int
    chosen: int
  Shell = ref object
    router: Router
    io: Io
    core: Core[Screen]        ## the app's data, and its view model
    decoder: Decoder
    canvas: Canvas            ## as last drawn
    sent: Grid                ## what the terminal shows
    focus, hover: int
    keyed: bool               ## whether the focus was moved by the keyboard, so it is drawn (a click's isn't)
    pointer: tuple[x, y: int]
    scrolls: Table[string, int]
    menu: seq[Menu]           ## the open menu, if there is one
    dark: bool
    back, ahead: seq[string]  ## the paths shown before this one, and after it, gone back from
    title: string

proc menuRect(m: Menu): Rect =
  var w = 0
  for item in m.items: w = max(w, width(item.label))
  rect(m.x, m.y, w + 4, m.items.len + 2)

proc drawMenu(c: var Canvas, m: Menu) =
  ## A menu over what is drawn, at its place moved onto the screen: its items in a box, the chosen one in reverse.
  let r = menuRect(m)
  let look = Look()
  var fill = ""
  for _ in 0 ..< r.w - 2: fill.add "─"
  c.put(r.x, r.y, "┌" & fill & "┐", look)
  for i, item in m.items:
    c.put(r.x, r.y + 1 + i, "│ " & item.label & " ".repeat(r.w - 4 - width(item.label)) & " │", look)
    if i == m.chosen: c.mark(rect(r.x + 1, r.y + 1 + i, r.w - 2, 1), {reverse})
  c.put(r.x, r.y + r.h - 1, "└" & fill & "┘", look)

proc show(s: Shell) =
  ## Draws the app as the data has it, and sends the terminal what changed.
  let (cols, rows) = s.io.size()
  var c = newCanvas(cols, rows)
  (c.focus, c.hover, c.scrolls) = ((if s.keyed: s.focus else: -1), s.hover, s.scrolls)
  let view = s.core.view.view
  draw(rules(s.core.db), view, c, Appearance(dark: s.dark))
  if s.menu.len > 0:
    var m = s.menu[0]
    let r = menuRect(m)
    m.x = max(0, min(m.x, cols - r.w))
    m.y = max(0, min(m.y, rows - r.h))
    s.menu[0] = m
    c.drawMenu(m)
  s.scrolls = c.scrolls
  s.canvas = c
  let title = navigationTitle(view)
  var bytes = diff(s.sent, c.grid, s.io.depth)
  if title != s.title:
    s.title = title
    bytes.add windowTitle(title)
  s.sent = c.grid
  s.io.write bytes

proc under(s: Shell, x, y: int, acts: bool): int =
  ## The topmost hit at a cell, one with an action if acts; -1 for none.
  result = -1
  for i in countdown(s.canvas.hits.high, 0):
    let h = s.canvas.hits[i]
    if h.rect.contains(x, y) and (not acts or h.action.kind != noAction): return i

proc hovered(s: Shell) =
  ## Draws again if what is under the pointer isn't what was.
  let now = s.under(s.pointer.x, s.pointer.y, true)
  if now != s.hover:
    s.hover = now
    s.show()

proc update(s: Shell, m: Msg) =
  ## Sends the core the message, and does what it asks, each request by its kind.
  for r in s.core.update(m):
    case r.kind
    of render:
      s.show()
      s.hovered()

proc go(s: Shell, path: string, remember = true) =
  ## Shows the page at the path, remembering the one shown, to go back to.
  if remember and path != current(s.core.db):
    s.back.add current(s.core.db)
    s.ahead.setLen 0
  s.update(navigate(path))

proc act(s: Shell, a: Action, at: Rect) =
  ## Does what a control does.
  case a.kind
  of noAction: discard
  of setValue:
    if a.selection == toProp(location): s.go(a.value)
    else: s.update(attributeNamed[string](a.selection).msg(a.value))
  of openMenu:
    var m = Menu(x: at.x, y: at.y + 1)
    for i, (label, value) in a.choices:
      m.items.add MenuItem(label: label, action: Action(kind: setValue, selection: a.selection, value: value))
      if value == a.value: m.chosen = i
    s.menu = @[m]
    s.show()

proc choose(s: Shell, item: MenuItem) =
  s.menu.setLen 0
  if item.copy != "": s.io.copy(item.copy)
  if item.action.kind != noAction: s.act(item.action, rect(0, 0, 0, 0))
  else: s.show()

proc contextMenu(s: Shell, x, y: int) =
  ## A right click's menu: a picker's options, or what can be done with what is under the pointer.
  for i in countdown(s.canvas.hits.high, 0):
    let h = s.canvas.hits[i]
    if not h.rect.contains(x, y): continue
    if h.action.kind == openMenu:
      s.act(h.action, h.rect)
      return
    if h.open == "" and h.copy.len == 0: continue
    var m = Menu(x: x, y: y + 1)
    if h.open != "": m.items.add MenuItem(label: h.open, action: h.action)
    for (label, text) in h.copy: m.items.add MenuItem(label: label, copy: text)
    s.menu = @[m]
    s.show()
    return

proc scroll(s: Shell, key: string, by: int) =
  s.scrolls[key] = s.scrolls.getOrDefault(key) + by
  s.show()

proc pageRegion(s: Shell): string =
  ## The region the keys scroll: the focused control's, else the page's, else the window's.
  if s.focus >= 0 and s.focus < s.canvas.hits.len and s.canvas.hits[s.focus].region >= 0:
    return s.canvas.regions[s.canvas.hits[s.focus].region].key
  for r in s.canvas.regions:
    if r.key.startsWith("page "): return r.key
  "window"

proc moveFocus(s: Shell, by: int, region = -2, group = 0): bool =
  ## Focuses the next control, or the one before, in the region or group, if given; whether there was one.
  let hits = s.canvas.hits
  if hits.len == 0: return false
  var i = s.focus
  for _ in 0 ..< hits.len:
    i = (i + by + hits.len) mod hits.len
    let h = hits[i]
    if h.action.kind == noAction or (region != -2 and h.region != region) or (group != 0 and h.group != group):
      continue
    s.focus = i
    return true

proc key(s: Shell, e: Event) =
  if s.menu.len > 0:
    case e.key
    of "up": s.menu[0].chosen = max(0, s.menu[0].chosen - 1)
    of "down": s.menu[0].chosen = min(s.menu[0].items.high, s.menu[0].chosen + 1)
    of "enter", " ": s.choose(s.menu[0].items[s.menu[0].chosen]); return
    of "escape", "q": s.menu.setLen 0
    else: discard
    s.show()
    return
  let focused = if s.focus >= 0 and s.focus < s.canvas.hits.len: s.canvas.hits[s.focus] else: Hit(region: -1)
  let rows = max(1, s.io.size().rows - 3)
  case e.key
  of "tab":
    s.keyed = true
    discard s.moveFocus(if e.shift: -1 else: 1)
    s.show()
  of "enter", " ":
    if s.focus >= 0: s.act(focused.action, focused.rect)
  of "up", "down":
    let by = if e.key == "up": -1 else: 1
    if e.alt: return
    if focused.region >= 0 and s.canvas.regions[focused.region].key == "sidebar":
      if s.moveFocus(by, focused.region): s.act(s.canvas.hits[s.focus].action, s.canvas.hits[s.focus].rect)
    else: s.scroll(s.pageRegion, by)
  of "left", "right":
    let by = if e.key == "left": -1 else: 1
    if e.alt:
      if by < 0 and s.back.len > 0:
        s.ahead.add current(s.core.db)
        s.go(s.back.pop, remember = false)
      elif by > 0 and s.ahead.len > 0:
        s.back.add current(s.core.db)
        s.go(s.ahead.pop, remember = false)
    elif focused.group != 0:
      if s.moveFocus(by, group = focused.group): s.act(s.canvas.hits[s.focus].action, s.canvas.hits[s.focus].rect)
  of "pageUp": s.scroll(s.pageRegion, -rows)
  of "pageDown": s.scroll(s.pageRegion, rows)
  of "home": s.scroll(s.pageRegion, -1_000_000)
  of "end": s.scroll(s.pageRegion, 1_000_000)
  of "b":
    if e.ctrl: s.update(sidebarVisibility.msg(if columns(s.core.db) == "detailOnly": "all" else: "detailOnly"))
  of "escape":
    if s.io.size().cols < compactWidth: s.update(compactColumn.msg("sidebar"))
  of "q":
    s.io.stop()
  of "c":
    if e.ctrl: s.io.stop()
  else: discard

proc mouse(s: Shell, e: Event) =
  s.pointer = (e.x, e.y)
  case e.button
  of wheelUp, wheelDown:
    if e.action != press or s.menu.len > 0: return
    for i in countdown(s.canvas.regions.high, 0):
      if s.canvas.regions[i].rect.contains(e.x, e.y):
        s.scroll(s.canvas.regions[i].key, if e.button == wheelUp: -3 else: 3)
        return
  of left, right:
    if e.action == motion and s.menu.len == 0:  # a drag
      s.hovered()
      return
    if e.action != press: return
    if s.menu.len > 0:
      let m = s.menu[0]
      let r = menuRect(m)
      if rect(r.x + 1, r.y + 1, r.w - 2, r.h - 2).contains(e.x, e.y): s.choose(m.items[e.y - r.y - 1])
      else:
        s.menu.setLen 0
        s.show()
      return
    if e.button == right:
      s.contextMenu(e.x, e.y)
      return
    let i = s.under(e.x, e.y, true)
    if i < 0: return
    (s.focus, s.keyed) = (i, false)
    s.act(s.canvas.hits[i].action, s.canvas.hits[i].rect)
  of noButton:
    if s.menu.len > 0:
      let r = menuRect(s.menu[0])
      if rect(r.x + 1, r.y + 1, r.w - 2, r.h - 2).contains(e.x, e.y) and s.menu[0].chosen != e.y - r.y - 1:
        s.menu[0].chosen = e.y - r.y - 1
        s.show()
    else: s.hovered()
  else: discard

proc find(s: Shell, name: string, link: bool): tuple[x, y, w, h: int] =
  ## Where the view with the identifier, or the link to the path, is on the screen, scrolled to first.
  for attempt in 0 .. 1:
    var whole = rect(0, 0, 0, 0)
    var region = -1
    if link:
      for h in s.canvas.hits:
        if h.action.selection == toProp(location) and h.action.value == name and h.rect.w > 0:
          return (h.rect.x, h.rect.y, h.rect.w, h.rect.h)
      return
    for n in s.canvas.named:
      if n.name == name: (whole, region) = (n.rect, n.region)
    if whole.w == 0: return
    let screen = rect(0, 0, s.canvas.grid.width, s.canvas.grid.height)
    let shown = if region >= 0: whole * s.canvas.regions[region].rect * screen else: whole * screen
    if shown.h == min(whole.h, screen.h) or attempt == 1 or region < 0:
      return (shown.x, shown.y, shown.w, shown.h)
    let r = s.canvas.regions[region]
    s.scroll(r.key, whole.y - r.rect.y)

proc start*(router: Router) =
  ## Runs the app in the terminal, until the reader quits.
  when defined(js):
    let io = browserIo()
  else:
    let io = posixIo()
    var dump = ""
    var facts = ""
    var dark, ansiOut = false
    for arg in commandLineParams():
      if arg.startsWith("--dump"): dump = if ':' in arg: arg.split(':', 1)[1] else: "100x30"
      elif arg.startsWith("--facts:"): facts = arg["--facts:".len .. ^1]
      elif arg == "--dark": dark = true
      elif arg == "--ansi": ansiOut = true
    if dump != "":
      let size = dump.split('x')
      var db = Db()
      if facts != "": db = db.update(factsMsg(facts))
      let c = draw(router, db, parseInt(size[0]), parseInt(size[1]), dark)
      echo (if ansiOut: diff(newGrid(0, 0), c.grid, trueColor) else: textOf(c.grid))
      quit 0
  let s = Shell(router: router, io: io, focus: -1, hover: -1, dark: true,
                core: initCore(screen(router)))
  io.run(Handlers(
    bytes: proc (bytes: string) =
      for e in s.decoder.feed(bytes):
        case e.kind
        of keyEvent: s.key(e)
        of mouseEvent: s.mouse(e)
        of schemeEvent:
          s.dark = e.dark
          s.show()
        of pasteEvent: discard,
    resize: proc () =
      s.sent = newGrid(0, 0)
      s.show(),
    facts: proc (json: string) = s.update(factsMsg(json)),
    scheme: proc (dark: bool) =
      s.dark = dark
      s.show(),
    find: proc (name: string, link: bool): tuple[x, y, w, h: int] = s.find(name, link)))
  when not defined(js): quit 0
