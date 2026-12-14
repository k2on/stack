## Renders views as HTML with classes (see `stylesheet`), styled by a theme's CSS variables.
import std/[options, sequtils, strutils]
import ui

proc escapeHtml*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"))
proc escapeAttribute*(s: string): string = escapeHtml(s).replace("\"", "&quot;")

type FontStyle = tuple[tag: string, size: int, weight: int]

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

proc rem(px: int): string =
  formatFloat(px / 16, ffDecimal, 4).strip(leading = false, chars = {'0'}).strip(leading = false, chars = {'.'}) & "rem"

proc fontFamily*(design: string): string =
  case design
  of "monospaced": "ui-monospace, SFMono-Regular, Menlo, Consolas, monospace"
  of "serif": "ui-serif, Georgia, serif"
  of "rounded": "ui-rounded, system-ui, sans-serif"
  else: "system-ui, sans-serif"

proc colorFallback(role: string): string =
  ## The CSS system color for a role, for pages without a theme; these follow light and dark mode too.
  case role
  of "secondary": "GrayText"
  of "accent": "LinkText"
  of "surface": "Canvas"
  else: "CanvasText"

proc attributes*(view: View, base = ""): string =
  ## The attributes for an element showing this view: the class attribute, with its base class (the primitive's,
  ## e.g. vstack) then one per modifier ui declares, e.g. font-title or fg-secondary, which `stylesheet` styles;
  ## and data-theme for the theme it shows, which the themes' stylesheet styles.
  var names = if base == "": @[] else: @[base]
  var theme = ""
  for m in view.modifiers:
    case m.name
    of "font": names.add "font-" & m.prop("style")
    of "fontDesign": names.add "design-" & m.prop("design")
    of "foregroundStyle": names.add "fg-" & m.prop("color")
    of "background": names.add "bg-" & m.prop("color")
    of "theme": theme = m.prop("name")
    else: discard
  if names.len > 0: result.add " class=\"" & names.join(" ") & "\""
  if theme != "": result.add " data-theme=\"" & escapeAttribute(theme) & "\""

proc primitives*(view: View, render: Render): Option[string] =
  proc children(): string =
    for c in view.children: result.add render(c)
  case view.kind
  of "text":
    # text with a font style is the matching element: largeTitle is <h1>, title <h2>, body <p>, caption <small>
    let font = view.getModifier("font")
    let tag = if font.isSome: fontStyle(font.get.prop("style")).tag else: "span"
    some("<" & tag & attributes(view) & ">" & escapeHtml(view.prop("value")) & "</" & tag & ">")
  of "vstack": some("<div" & attributes(view, "vstack") & ">" & children() & "</div>")
  of "hstack": some("<div" & attributes(view, "hstack") & ">" & children() & "</div>")
  of "picker":
    # the option with the picker's value is selected; data-selection names what choosing sets, for the app
    var options = ""
    for o in view.children:
      options.add "<option value=\"" & escapeAttribute(o.prop("value")) & "\"" &
        (if o.prop("value") == view.prop("value"): " selected" else: "") & ">" & escapeHtml(o.prop("label")) & "</option>"
    some("<label" & attributes(view, "picker") & "><span>" & escapeHtml(view.prop("label")) & "</span><select " &
         "data-selection=\"" & escapeAttribute(view.prop("selection")) & "\">" & options & "</select></label>")
  else: none(string)

proc html*(view: View): string = render([Rule(primitives)], view)

# ---- formatting ----

const blockTags = ["html", "head", "body", "main", "div", "section", "nav", "header", "footer", "ul", "ol"]

type Node = object
  tag: string    ## "" for text
  open: string   ## the start tag as written, or the text
  kids: seq[Node]

proc parse(html: string, i: var int, tag: string): seq[Node] =
  ## The nodes up to </tag>, from HTML as views render it: escaped text and balanced tags.
  while i < html.len:
    if html[i] != '<':
      let j = html.find('<', i)
      let stop = if j < 0: html.len else: j
      result.add Node(open: html[i ..< stop])
      i = stop
    elif html.continuesWith("</", i):
      i = html.find('>', i) + 1
      return
    else:
      var j = i + 1
      var quote = '\0'
      while j < html.len and (html[j] != '>' or quote != '\0'):
        if html[j] == '"' and quote == '\0': quote = '"'
        elif html[j] == quote: quote = '\0'
        inc j
      let open = html[i .. j]
      var name = ""
      for c in open[1 .. ^1]:
        if c in {'a'..'z', 'A'..'Z', '0'..'9'}: name.add c
        else: break
      i = j + 1
      result.add Node(tag: name, open: open, kids: parse(html, i, name))

proc isBlock(n: Node): bool = n.tag in blockTags or n.kids.anyIt(it.isBlock)

proc format(n: Node, depth: int): string =
  let pad = "  ".repeat(depth)
  if n.tag == "": return pad & n.open
  if not n.isBlock:
    result = pad & n.open
    for k in n.kids: result.add format(k, 0)
    return result & "</" & n.tag & ">"
  result = pad & n.open & "\n"
  for k in n.kids: result.add format(k, depth + 1) & "\n"
  result.add pad & "</" & n.tag & ">"

proc pretty*(html: string, depth = 0): string =
  ## The HTML indented, an element to a line, with text and elements inside text kept on their line.
  var i = 0
  parse(html, i, "").mapIt(format(it, depth)).join("\n")

# ---- stylesheets ----

proc rule(selector: string, declarations: openArray[string]): string =
  selector & " { " & declarations.join("; ") & " }\n"

proc ruleSet(selector: string, declarations: openArray[string]): string =
  selector & " {\n" & declarations.mapIt("  " & it & ";\n").join("") & "}\n"

proc classRules(): seq[(string, string, seq[string])] =
  ## Every class views render with: the class, the selector of a rule for it, and the rule's declarations.
  result = @[("vstack", ".vstack", @["display: flex", "flex-direction: column"]),
             ("hstack", ".hstack", @["display: flex", "flex-direction: row"]),
             ("picker", ".picker", @["display: inline-flex", "gap: 0.5em", "align-items: baseline"]),
             ("picker", ".picker select", @["font: inherit", "color: inherit"])]
  for style in TextStyle:
    let f = fontStyle($style)
    let v = "--stack-" & $style
    result.add ("font-" & $style, ".font-" & $style, @["font-size: var(" & v & "-size, " & rem(f.size) & ")",
      "font-weight: var(" & v & "-weight, " & $f.weight & ")", "font-family: var(" & v & "-face, inherit)", "margin: 0"])
  for design in FontDesign:
    result.add ("design-" & $design, ".design-" & $design, @["font-family: " & fontFamily($design)])
  for role in ColorRole:
    result.add ("fg-" & $role, ".fg-" & $role, @["color: var(--stack-" & $role & ", " & colorFallback($role) & ")"])
  for role in ColorRole:
    result.add ("bg-" & $role, ".bg-" & $role, @["background: var(--stack-" & $role & ", " & colorFallback($role) & ")"])

proc stylesheet*(used: openArray[string]): string =
  ## The rules for the classes views render with (see `classes`) that are in `used`. Values come from the theme's
  ## variables, with the platform's defaults when a page has no theme. Inherited modifiers are CSS properties that
  ## inherit too, so they reach everything inside. Sizes are in rem, so they follow the reader's text size.
  for (name, selector, declarations) in classRules():
    if name in used: result.add rule(selector, declarations)

proc stylesheet*(): string =
  ## The rules for every class, for HTML that isn't known ahead, e.g. views rendered as the app runs.
  for (_, selector, declarations) in classRules(): result.add rule(selector, declarations)

proc classesIn*(html: string): seq[string] =
  ## The class names used in rendered HTML, each once, so a page's stylesheet can have just those.
  var i = html.find(" class=\"")
  while i >= 0:
    let start = i + " class=\"".len
    let stop = html.find('"', start)
    for name in html[start ..< stop].splitWhitespace:
      if name notin result: result.add name
    i = html.find(" class=\"", stop)

proc pageStylesheet*(): string =
  ## A whole page's look: the theme's colors and design for its body and links.
  rule("body", ["margin: 0", "color: var(--stack-primary, CanvasText)", "background: var(--stack-surface, Canvas)",
                "font-family: var(--stack-design, system-ui, sans-serif)"]) &
    rule("a", ["color: var(--stack-accent, LinkText)"])

proc colors(p: Palette): seq[string] =
  for role in ColorRole: result.add "--stack-" & $role & ": " & p.colorOf(role)

proc typeVars(t: Theme): seq[string] =
  ## A theme's design and text styles as CSS variables.
  result = @["--stack-design: " & fontFamily($t.design)]
  for style in TextStyle:
    let base = fontStyle($style)
    let tok = t.typeToken(style)
    result.add "--stack-" & $style & "-size: " & rem(if tok.size > 0: tok.size else: base.size)
    result.add "--stack-" & $style & "-weight: " & $(if tok.weight > 0: tok.weight else: base.weight)
    # initial leaves the variable unset, so text keeps the font around it
    result.add "--stack-" & $style & "-face: " & (if tok.face != "": "\"" & tok.face & "\"" else: "initial")

proc declarations(t, over: Theme): seq[string] =
  ## A theme's light colors, and the type that differs from what it is over: the platform's defaults for the
  ## default theme, the default theme for the others (whose variables it still sets on :root).
  result = @["color-scheme: " & (if t.adapts: "light dark" elif t.isDark: "dark" else: "light")]
  result.add colors(t.light)
  let under = typeVars(over)
  for i, v in typeVars(t):
    if v != under[i]: result.add v

proc stylesheet*(themes: Themes): string =
  ## The themes as CSS variables: the default's on :root, and each one's for an element showing it (its
  ## data-theme) and for the page holding that element, so the page's colors follow; the dark colors under
  ## prefers-color-scheme, so the browser switches them live.
  check(themes)
  result = "\n" & rule("[data-theme]", ["color: var(--stack-primary)", "font-family: var(--stack-design)"])
  for i, t in all(themes):
    let named = "[data-theme=\"" & t.name & "\"]"
    let sel = (if i == 0: ":root, " else: "") & ":root:has(" & named & "), " & named
    result.add "\n" & ruleSet(sel, declarations(t, if i == 0: Theme() else: themes.default))
    if t.adapts:
      result.add "\n@media (prefers-color-scheme: dark) {\n" & ruleSet(sel, colors(t.dark)).strip(leading = false).indent(2) & "\n}\n"
