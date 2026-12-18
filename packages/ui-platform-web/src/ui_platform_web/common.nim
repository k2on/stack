## What the web platform's primitives and modifiers share: elements, escaping, CSS, and the type and color
## defaults.
import std/[sequtils, strutils]
import ui

proc escapeHtml*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"))
proc escapeAttribute*(s: string): string = escapeHtml(s).replace("\"", "&quot;")

type
  Render* = proc (view: View): string
    ## The HTML for a view inside the one being drawn.
  Html* = proc (view: View, render: Render): string
    ## The HTML for a view, given how to draw the views inside it.
  Rule* = tuple[kind: string, html: Html]
    ## How to draw one kind of view. A package that declares primitives gives a rule for each.
  Css* = seq[(string, seq[string])]
    ## A part's CSS: for a primitive, (what follows its class in the selector, declarations), "" for the class
    ## itself; for a modifier, (a value, the declarations for its class).
  ClassRule* = tuple[class, selector: string, declarations: seq[string]]
  ClassCss* = seq[(string, seq[string])]
    ## The CSS for one class of a modifier whose values can be anything (padding's lengths): (a selector, with $
    ## for the class's, declarations).
    ## A CSS rule for a class views render with; a page's stylesheet has those of the classes it uses.

proc class*(m: Modifier): string =
  ## A modifier's class: its name and values, font-title or theme-mono; its name alone for one given no props,
  ## padding(); "" for one whose values are "", the default theme. A frame's says which value is which, as either
  ## size may be left out: frame-w700-leading, frame-winfinity-hinfinity-topLeading.
  if m.name == "navigationTitle": return ""  # any text; it's shown by the toolbar around it
  if m.name == "screenshot":  # an identifier, or for the whole window nothing (see modifiers/screenshot)
    return if m.prop("name") == "": "" else: "accessibilityIdentifier-" & m.prop("name")
  if m.name == "frame":
    result = "frame"
    for (k, v) in m.props:
      result.add "-" & (if k == "maxWidth": "w" elif k == "maxHeight": "h" else: "") & v
    return
  let values = m.props.mapIt(it[1]).filterIt(it != "")
  if values.len > 0: m.name & "-" & values.join("-") elif m.props.len == 0: m.name else: ""

proc navigationTitle*(view: View): string =
  ## The title the view gives what the window shows: the innermost navigationTitle in it, as in SwiftUI, or "".
  ## The last child's first, as a split view's window has its detail's title, not its sidebar's.
  for i in countdown(view.children.high, 0):
    let c = view.children[i]
    let t = navigationTitle(c)
    if t != "": return t
  for m in view.modifiers:
    for c in m.children:
      let t = navigationTitle(c)
      if t != "": return t
  for i in countdown(view.modifiers.high, 0):
    if view.modifiers[i].name == "navigationTitle": return view.modifiers[i].prop("title")
  ""

proc render*(rules: openArray[Rule], view: View): string =
  ## The HTML for a view, by the rule for its kind. A frame, as in SwiftUI, is a box of its own around the view:
  ## the view goes in it with the modifiers before the frame, and the box has the frame and those after. A
  ## toolbar is too, with its items in a bar above the view.
  var last = -1
  for i, m in view.modifiers:
    if m.name in ["frame", "toolbar"]: last = i
  if last >= 0:
    var inside = view
    inside.modifiers = view.modifiers[0 ..< last]
    let box = view.modifiers[last]
    let classes = (if box.name == "frame": @["frame"] else: @[]) &
                  view.modifiers[last .. ^1].mapIt(class(it)).filterIt(it != "")
    # a toolbar's bar has the title of what it's around, leading, as a Mac's title bar does, then its items
    let title = if box.name == "toolbar": navigationTitle(inside) else: ""
    let bar = if box.name == "toolbar":
                "<div class=\"toolbarItems\">" &
                  (if title == "": "" else: "<span class=\"navigationTitle\">" & escapeHtml(title) & "</span>") &
                  box.children.mapIt(render(rules, it)).join("") & "</div>"
              else: ""
    return "<div class=\"" & classes.join(" ") & "\">" & bar & render(rules, inside) & "</div>"
  let all = @rules
  proc inner(child: View): string = render(all, child)
  for r in rules:
    if r.kind == view.kind: return r.html(view, inner)
  raise newException(ValueError, "no HTML for " & view.kind)

proc attributes*(view: View, base = ""): string =
  ## The class attribute for an element showing this view: its base class (the primitive's, e.g. vstack) then one
  ## per modifier, which `stylesheet` styles.
  let classes = (@[base] & view.modifiers.mapIt(class(it))).filterIt(it != "")
  if classes.len > 0: " class=\"" & escapeAttribute(classes.join(" ")) & "\"" else: ""

proc element*(tag: string, view: View, inner: string, base = ""): string =
  "<" & tag & attributes(view, base) & ">" & inner & "</" & tag & ">"

proc box*(view: View, render: Render): string =
  ## A primitive with no HTML of its own: a div with its kind as class, holding its children.
  element("div", view, view.children.mapIt(render(it)).join(""), view.kind)

proc rule*(selector: string, declarations: openArray[string]): string =
  selector & " { " & declarations.join("; ") & " }\n"

proc rem*(px: int): string =
  formatFloat(px / 16, ffDecimal, 4).strip(leading = false, chars = {'0'}).strip(leading = false, chars = {'.'}) & "rem"

proc stack*(tag: string, view: View, render: Render, kind: string): string =
  ## A stack's element: its kind's class and its alignment's, and its spacing, when it has one, as its gap.
  var classes = kind
  if view.prop("alignment") notin ["", "center"]: classes.add " align-" & view.prop("alignment")
  let spacing = view.prop("spacing")
  let gap = if spacing == "": "" else: " style=\"gap: " & rem(parseInt(spacing)) & "\""
  "<" & tag & attributes(view, classes) & gap & ">" & view.children.mapIt(render(it)).join("") & "</" & tag & ">"

type FontStyle* = tuple[tag: string, size: int, weight: int]

proc fontStyle*(style: string): FontStyle =
  ## The element for text in a style, and its size in px and weight, from Apple's default sizes.
  case style
  of "largeTitle": ("h1", 34, 400)
  of "title": ("h2", 28, 400)
  of "title2": ("h3", 22, 400)
  of "title3": ("h4", 20, 400)
  of "headline": ("h5", 17, 600)
  of "subheadline": ("h6", 15, 400)
  of "callout": ("p", 16, 400)
  of "footnote": ("small", 13, 400)
  of "caption": ("small", 12, 400)
  of "caption2": ("small", 11, 400)
  else: ("p", 17, 400)

proc fontFamily*(design: string): string =
  ## The CSS font families for a font design.
  case design
  of "monospaced": "ui-monospace, SFMono-Regular, Menlo, Consolas, monospace"
  of "serif": "ui-serif, Georgia, serif"
  of "rounded": "ui-rounded, system-ui, sans-serif"
  else: "system-ui, sans-serif"

proc colorFallback*(role: string): string =
  ## The CSS system color for a role, for pages without a theme; these follow light and dark mode too.
  case role
  of "secondary": "GrayText"
  of "accent": "LinkText"
  of "surface": "Canvas"
  of "separator": "color-mix(in srgb, CanvasText 15%, Canvas)"
  of "secondarySurface": "color-mix(in srgb, CanvasText 5%, Canvas)"
  of "selection": "color-mix(in srgb, CanvasText 12%, Canvas)"
  of "bar": "Canvas"
  else: "CanvasText"

const compactWidth* = "(max-width: 40rem)"
  ## A compact window, as SwiftUI's compact size class: a phone's, or a narrow one.

proc styleVar*(part: string, state: State, property: string): string =
  ## The CSS variable a theme's style for the part in the state sets a property in: --sidebar-row-selected-background.
  "--" & part.replace('.', '-') & (if state == normal: "" else: "-" & $state) & "-" & property

proc styled*(part: string, state: State, declarations: openArray[(string, string, string)]): seq[string] =
  ## Declarations of a part's CSS that its theme's style sets (see themes), each (CSS property, the style's
  ## property, the web's own value): "background: var(--sidebar-background, none)". In a state but normal, the
  ## normal style's value where the state's has none.
  for (css, property, own) in declarations:
    let fallback = if state == normal: own else: "var(" & styleVar(part, normal, property) & ", " & own & ")"
    result.add css & ": var(" & styleVar(part, state, property) & ", " & fallback & ")"
