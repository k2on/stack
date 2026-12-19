## Views laid out in cells, as SwiftUI lays out its own: a view is offered a size, says the size it takes, and is
## drawn in the rect it is placed in. Each view is a Node: its size for an offer, which it keeps, and how it draws.
## A length in points is cells of 8 by 16 points, a terminal's cell being about twice as tall as it is wide.
##
## Drawing is on a Canvas: the grid, clipped to the rect being drawn in, and what a reader can work there, each
## control's Hit (its rect on the screen and what clicking it does), each scroll region, and each view with an
## identifier, for screenshots.
import std/[strutils, tables, unicode]
import ui
import cells, themes
export tables

type
  Rect* = object
    x*, y*, w*, h*: int
  Size* = tuple[w, h: int]
  Offer* = tuple[w, h: int]
    ## The room a view is offered in cells; -1 for as much as it wants (in a scroll view, its height).

  ActionKind* = enum
    noAction   ## nothing to do: a hit only for what a right click copies
    setValue   ## sets selection to value, as a button does
    openMenu   ## opens a menu of choices, each setting selection to its value: a picker's
  Choice* = tuple[label, value: string]
  Action* = object
    kind*: ActionKind
    selection*, value*: string
    choices*: seq[Choice]
  Hit* = object
    ## Something under the pointer: a control, or text a right click can copy.
    rect*: Rect                   ## on the screen, as much as is shown
    action*: Action
    copy*: seq[Choice]            ## what a right click offers to copy: (its item's label, the text)
    open*: string                 ## a right click's item that does the action, as a link's Open; "" for none
    group*: int                   ## the options of one picker share a group, which arrows move in; 0 for none
    region*: int                  ## the scroll region it is in, an index in regions; -1 for none
  Region* = object
    key*: string                  ## its scroll offset's, in Canvas.scrolls
    rect*: Rect
    content*: int                 ## the height of what scrolls in it
  Canvas* = object
    grid*: Grid
    clip*: Rect
    hits*: seq[Hit]
    regions*: seq[Region]
    region*: int                  ## the region being drawn in, or -1
    named*: seq[tuple[name: string, rect: Rect, region: int]]  ## views with an identifier, their whole rects
    focus*, hover*: int           ## the hits focused and under the pointer, or -1
    scrolls*: Table[string, int]  ## each region's offset, in rows
    groups*: int

  Ctx* = object
    ## What a view inherits from those around it.
    look*: Look                   ## its text's colors and attributes (foregroundStyle)
    appearance*: Appearance
    buttonStyle*, toggleStyle*: string
    list*: bool                   ## in a list's rows (a sidebar's), which a row of it draws as one
    bar*: bool                    ## in a bar (a toolbar's), where a picker shows its choice alone
    selected*: string             ## the value of the list's selection, whose row is shown chosen

  Node* = ref object
    measure*: proc (o: Offer): Size
    draw*: proc (c: var Canvas, r: Rect)
    flexW*, flexH*: bool          ## takes the width, the height, it is offered
    spacer*: bool
    sizes: seq[(Offer, Size)]

  Build* = proc (view: View, ctx: Ctx): Node
    ## The node for a view inside the one being built.
  Rule* = tuple[kind: string, node: proc (view: View, ctx: Ctx, build: Build): Node]
    ## How one kind of view is laid out and drawn. A package that declares primitives gives a rule for each.
  Inherit* = proc (m: Modifier, ctx: var Ctx) {.nimcall.}
  Wrap* = proc (m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node {.nimcall.}
    ## The node for a view with a modifier, around the node for it without: given how to build views inside it
    ## (a toolbar's items) and the view it is on.

proc rect*(x, y, w, h: int): Rect = Rect(x: x, y: y, w: max(w, 0), h: max(h, 0))

proc `*`*(a, b: Rect): Rect =
  ## Where two rects overlap.
  let x = max(a.x, b.x)
  let y = max(a.y, b.y)
  rect(x, y, min(a.x + a.w, b.x + b.w) - x, min(a.y + a.h, b.y + b.h) - y)

proc contains*(r: Rect, x, y: int): bool = x >= r.x and y >= r.y and x < r.x + r.w and y < r.y + r.h

proc cells*(points: int, vertical = false): int =
  ## A length in points as cells: 8 points to a column, 16 to a row, to the nearest.
  let unit = if vertical: 16 else: 8
  (points + unit div 2) div unit

proc size*(n: Node, o: Offer): Size =
  ## The node's size for the offer, worked out once.
  for (offer, s) in n.sizes:
    if offer == o: return s
  result = n.measure(o)
  n.sizes.add (o, result)

proc newCanvas*(width, height: int): Canvas =
  Canvas(grid: newGrid(width, height), clip: rect(0, 0, width, height), region: -1, focus: -1, hover: -1)

proc put*(c: var Canvas, x, y: int, s: string, look: Look) =
  ## Text at a cell, clipped, on whatever background is there: its colors and reverse video stay under it.
  var x = x
  if y < c.clip.y or y >= c.clip.y + c.clip.h: return
  for r in s.runes:
    let w = cellWidth(r)
    if w == 0: continue
    if x >= c.clip.x and x + w <= c.clip.x + c.clip.w:
      let under = c.grid[x, y].look
      c.grid[x, y] = Cell(text: $r, look: look.over(Look(bg: under.bg, attrs: under.attrs * {reverse})))
      if w == 2: c.grid[x + 1, y] = Cell(text: "", look: c.grid[x, y].look)
    x += w

proc paint*(c: var Canvas, r: Rect, look: Look) =
  ## A background over the cells of a rect, clipped: its color and attributes under what is drawn there.
  let r = r * c.clip
  for y in r.y ..< r.y + r.h:
    for x in r.x ..< r.x + r.w:
      var cell = c.grid[x, y]
      cell.look = look.over(cell.look)
      c.grid[x, y] = cell

proc mark*(c: var Canvas, r: Rect, attrs: set[Attr]) =
  ## Attributes added to what is drawn in a rect: a control's focus, or the pointer over it.
  paint(c, r, Look(attrs: attrs))

proc hit*(c: var Canvas, r: Rect, h: Hit): int =
  ## Records something the reader can work in the rect; its index, which is the focused or hovered one's if it is.
  var h = h
  h.rect = r * c.clip
  h.region = c.region
  c.hits.add h
  c.hits.high

proc highlighted*(c: Canvas, i: int): bool = i == c.focus or i == c.hover
  ## Whether the hit is focused or under the pointer.

proc leaf*(measure: proc (o: Offer): Size, draw: proc (c: var Canvas, r: Rect)): Node =
  Node(measure: measure, draw: draw)

proc empty*(): Node = leaf(proc (o: Offer): Size = (0, 0), proc (c: var Canvas, r: Rect) = discard)

# ---- stacks ----

proc along(s: Size, vertical: bool): int = (if vertical: s.h else: s.w)
proc across(s: Size, vertical: bool): int = (if vertical: s.w else: s.h)
proc offer(along, across: int, vertical: bool): Offer = (if vertical: (across, along) else: (along, across))

proc stackSizes(kids: seq[Node], o: Offer, vertical: bool, spacing: int): seq[Size] =
  ## Each child's size in a stack offered o, as SwiftUI's: the children that don't flex first, each offered what
  ## is left, then those that do (a spacer, a frame as large as there's room for), sharing what is left after them.
  result = newSeq[Size](kids.len)
  let room = if vertical: o.h else: o.w
  let side = if vertical: o.w else: o.h
  proc flexes(n: Node): bool = n.spacer or (if vertical: n.flexH else: n.flexW)
  var left = room - spacing * max(kids.len - 1, 0)
  var flexible = 0
  for n in kids:
    if flexes(n): inc flexible
  for i, n in kids:
    if flexes(n): continue
    result[i] = n.size(offer((if room < 0: -1 else: max(0, left - flexible)), side, vertical))
    left -= along(result[i], vertical)
  var k = 0
  for i, n in kids:
    if not flexes(n): continue
    let share = if room < 0: -1 else: max(0, left) div flexible + (if k < max(0, left) mod flexible: 1 else: 0)
    inc k
    if n.spacer:
      result[i] = offer(max(share, 1), 0, vertical)
      if room < 0: result[i] = offer(1, 0, vertical)
    else: result[i] = n.size(offer(share, side, vertical))

proc stack*(kids: seq[Node], vertical: bool, spacing = 0, alignment = 0): Node =
  ## A row or column of nodes, spacing cells between them, aligned across it: -1 at its start (top, leading), 0
  ## centered, 1 at its end.
  result = Node()
  for n in kids:
    if n.spacer or (if vertical: n.flexH else: n.flexW):
      if vertical: result.flexH = true else: result.flexW = true
    if not n.spacer and (if vertical: n.flexW else: n.flexH):
      if vertical: result.flexW = true else: result.flexH = true
  result.measure = proc (o: Offer): Size =
    var length, thickness = 0
    for s in stackSizes(kids, o, vertical, spacing):
      length += along(s, vertical)
      thickness = max(thickness, across(s, vertical))
    length += spacing * max(kids.len - 1, 0)
    offer(length, thickness, vertical)
  result.draw = proc (c: var Canvas, r: Rect) =
    let sizes = stackSizes(kids, (r.w, r.h), vertical, spacing)
    var at = if vertical: r.y else: r.x
    for i, n in kids:
      let s = sizes[i]
      let room = if vertical: r.w else: r.h
      let start = if vertical: r.x else: r.y
      let side = start + (if alignment < 0: 0 elif alignment > 0: room - across(s, vertical)
                          else: (room - across(s, vertical)) div 2)
      if vertical: n.draw(c, rect(side, at, s.w, s.h)) else: n.draw(c, rect(at, side, s.w, s.h))
      at += along(s, vertical) + spacing

proc place*(inner: Node, r: Rect, alignment: string): Rect =
  ## Where a node goes in a rect by an Alignment's name (topLeading, center, ...), at its size for the rect.
  let s = inner.size((r.w, r.h))
  let x = if alignment.endsWith("eading"): r.x
          elif alignment.endsWith("railing"): r.x + r.w - s.w
          else: r.x + (r.w - s.w) div 2
  let y = if alignment.startsWith("top"): r.y
          elif alignment.startsWith("bottom"): r.y + r.h - s.h
          else: r.y + (r.h - s.h) div 2
  rect(x, y, s.w, s.h)

proc scrolling*(key: string, content: Node, centered = false): Node =
  ## A scroll view: its content offered its width and, at least, its height, drawn from its offset down, which the
  ## reader scrolls (a page in its column, as a native app's is), from its top, or centered where it is shorter
  ## than its room, as a window's view is. Its offset is the canvas's, by its key.
  result = Node(flexW: true, flexH: true)
  result.measure = proc (o: Offer): Size =
    let s = content.size((o.w, -1))
    ((if o.w < 0: s.w else: o.w), if o.h < 0: s.h else: o.h)
  result.draw = proc (c: var Canvas, r: Rect) =
    # offered no height, as SwiftUI's ScrollView offers its content, so it is its own height, then given at least
    # the scroll view's
    let s = content.size((r.w, -1))
    let height = max(s.h, r.h)
    let offset = max(0, min(c.scrolls.getOrDefault(key), height - r.h))
    c.scrolls[key] = offset
    c.regions.add Region(key: key, rect: r * c.clip, content: height)
    let (clip, region) = (c.clip, c.region)
    c.clip = c.clip * r
    c.region = c.regions.high
    content.draw(c, place(content, rect(r.x, r.y - offset, r.w, height), if centered and s.h <= r.h: "center" else: "top"))
    (c.clip, c.region) = (clip, region)

proc wrap*(text: string, width: int): seq[string] =
  ## Text broken into lines no wider than width, between words where it can, at its line breaks too; width -1
  ## for its own lines.
  for paragraph in text.split('\n'):
    if width < 0:
      result.add paragraph
      continue
    var line = ""
    for word in paragraph.split(' '):
      var word = word
      let candidate = if line == "": word else: line & " " & word
      if width(candidate) <= width:
        line = candidate
        continue
      if line != "": result.add line
      line = ""
      while width(word) > width and width > 0:  # a word too long for a line, cut
        var cut = ""
        for r in word.runes:
          if width(cut & $r) > width: break
          cut.add $r
        result.add cut
        word = word[cut.len .. ^1]
      line = word
    result.add line

proc parseIntOr*(s: string, default = 0): int =
  ## A number prop, or default where it has none.
  try: parseInt(s) except ValueError: default

proc navigationTitle*(view: View): string =
  ## The title the view gives what the window shows: the innermost navigationTitle in it, as in SwiftUI, the last
  ## child's first, as a split view's window has its page's title, not its sidebar's; or "".
  for i in countdown(view.children.high, 0):
    let t = navigationTitle(view.children[i])
    if t != "": return t
  for m in view.modifiers:
    for c in m.children:
      let t = navigationTitle(c)
      if t != "": return t
  for i in countdown(view.modifiers.high, 0):
    if view.modifiers[i].name == "navigationTitle": return view.modifiers[i].prop("title")
