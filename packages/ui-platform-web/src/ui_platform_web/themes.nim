## The themes as CSS variables, which the classes of primitives and modifiers use.
import std/[sequtils, strutils]
import ui
import common

proc ruleSet(selector: string, declarations: openArray[string]): string =
  selector & " {\n" & declarations.mapIt("  " & it & ";\n").join("") & "}\n"

proc colors(p: Palette, under: openArray[Palette]): seq[string] =
  ## The palette's colors, and initial for a role it leaves to the platform that one it sits over sets.
  for role in ColorRole:
    if p.colorOf(role) != "": result.add "--" & $role & ": " & p.colorOf(role)
    elif under.anyIt(it.colorOf(role) != ""): result.add "--" & $role & ": initial"

proc typeVars(t: Theme): seq[string] =
  ## A theme's design and text styles as CSS variables.
  result = @["--design: " & (if t.design.isSome: fontFamily($t.design.get) else: "initial")]
  for style in TextStyle:
    let base = fontStyle($style)
    let tok = t.typeToken(style)
    result.add "--" & $style & "-size: " & rem(if tok.size > 0: tok.size else: base.size)
    result.add "--" & $style & "-weight: " & $(if tok.weight > 0: tok.weight else: base.weight)
    # initial leaves the variable unset, so text keeps the font around it
    result.add "--" & $style & "-face: " & (if tok.face != "": "\"" & tok.face & "\"" else: "initial")

proc px(n: float): string =
  (if n == float(int(n)): $int(n) else: $n) & "px"

proc paintCss(p: Paint): string =
  result = if p.role.isSome: "var(--" & $p.role.get & ", " & colorFallback($p.role.get) & ")" else: p.hex
  if p.opacity.isSome: result = "color-mix(in srgb, " & result & " " & $int(p.opacity.get * 100) & "%, transparent)"

proc styleVars(styles: openArray[PartStyle]): seq[(string, string)] =
  ## Styles as CSS variables, which the parts' CSS reads (see common's styled).
  for s in styles:
    let st = s.style
    template add(property, value: string) = result.add (styleVar(s.part, s.state, property), value)
    if st.background.isSome: add("background", paintCss(st.background.get))
    if st.foreground.isSome: add("color", paintCss(st.foreground.get))
    if st.border.isSome:
      let line = px(st.borderWidth.get(1.0)) & " solid " & paintCss(st.border.get)
      for edge in [Edges.top, Edges.bottom, Edges.leading, Edges.trailing]:
        if st.borders.card == 0 or edge in st.borders: add("border-" & $edge, line)
    if st.radius.isSome: add("radius", px(st.radius.get))
    if st.padding.isSome:
      let p = st.padding.get
      add("padding", px(p.top) & " " & px(p.trailing) & " " & px(p.bottom) & " " & px(p.leading))
      add("padding-leading", px(p.leading))  # alone, for a part whose leading padding another adds to
    if st.width.isSome: add("width", px(st.width.get))
    if st.height.isSome: add("height", px(st.height.get))
    if st.size.isSome: add("size", px(st.size.get))
    if st.weight.isSome: add("weight", $st.weight.get)
    if st.uppercase.isSome: add("case", if st.uppercase.get: "uppercase" else: "none")
    if st.duration.isSome: add("duration", $st.duration.get & "s")
    if st.blur.isSome: add("blur", "blur(" & px(st.blur.get) & ")")
    if st.curve.isSome:
      add("curve", case st.curve.get
                   of ease: "ease"
                   of linear: "linear"
                   of easeIn: "ease-in"
                   of easeOut: "ease-out"
                   of easeInOut: "ease-in-out")

proc styleDeclarations(t, over: Theme): seq[string] =
  ## The theme's style variables, and initial for one the theme it is over sets that it doesn't, in a regular
  ## window or a compact one, so the part's own value shows.
  let mine = styleVars(t.styles)
  for (name, value) in mine: result.add name & ": " & value
  for (name, _) in styleVars(over.styles & over.compact.styles):
    if not mine.anyIt(it[0] == name): result.add name & ": initial"

proc compactDeclarations(t: Theme): seq[string] =
  ## How the theme differs in a compact window: its compact light colors, and its compact styles, each in place of
  ## the regular one for its part and state, so a property that one sets and this one doesn't is the part's own.
  for role in ColorRole:
    if t.compact.light.colorOf(role) != "": result.add "--" & $role & ": " & t.compact.light.colorOf(role)
  let compact = styleVars(t.compact.styles)
  for (name, value) in compact: result.add name & ": " & value
  for s in t.styles:
    if t.compact.styles.anyIt(it.part == s.part and it.state == s.state):
      for (name, _) in styleVars([s]):
        if not compact.anyIt(it[0] == name): result.add name & ": initial"

proc compactDark(t: Theme): seq[string] =
  ## The theme's dark colors in a compact window, for each role its compact colors change.
  for role in ColorRole:
    if t.compact.light.colorOf(role) != "" or t.compact.dark.colorOf(role) != "":
      let c = t.compactColor(role, dark = true)
      result.add "--" & $role & ": " & (if c == "": "initial" else: c)

proc declarations(t, over: Theme): seq[string] =
  ## A theme's light colors, and the type that differs from what it is over: the platform's defaults for the
  ## default theme, the default theme for the others (whose variables it still sets on :root).
  # a theme with no colors of its own leaves the page the browser's (normal: light, as a page with no theme is)
  if t.colored: result.add "color-scheme: " & (if t.followsSystem: "light dark" elif t.isDark: "dark" else: "light")
  elif over.colored: result.add "color-scheme: normal"
  result.add colors(t.light, [over.light, over.dark, over.compact.light, over.compact.dark])
  let under = typeVars(over)
  for i, v in typeVars(t):
    if v != under[i]: result.add v
  result.add styleDeclarations(t, over)

proc stylesheet*(themes: Themes): string =
  ## The themes as CSS variables: the default's on :root, and each one's for an element showing it (its
  ## theme-name class, from .theme) and for the page holding that element, so the page's colors follow; the dark
  ## colors under prefers-color-scheme, so the browser switches them live; and in a compact window (compactWidth),
  ## how each differs there.
  check(themes)
  result = "\n" & rule(all(themes).mapIt(".theme-" & it.name).join(", "), ["color: var(--primary)", "font-family: var(--design)"])
  for i, t in all(themes):
    let named = ".theme-" & t.name
    let sel = (if i == 0: ":root, " else: "") & ":root:has(" & named & "), " & named
    let over = if i == 0: Theme() else: themes.default
    let declared = declarations(t, over)
    if declared.len > 0: result.add "\n" & ruleSet(sel, declared)
    let dark = colors(t.dark, [t.light, over.light, over.dark])
    if (t.adapts or over.adapts) and dark.len > 0:
      result.add "\n@media (prefers-color-scheme: dark) {\n" & ruleSet(sel, dark).strip(leading = false).indent(2) & "\n}\n"
    let compact = compactDeclarations(t)
    if compact.len > 0:
      result.add "\n@media " & compactWidth & " {\n" & ruleSet(sel, compact).strip(leading = false).indent(2) & "\n}\n"
    let compactDarkColors = compactDark(t)
    if compactDarkColors.len > 0:
      result.add "\n@media " & compactWidth & " and (prefers-color-scheme: dark) {\n" &
        ruleSet(sel, compactDarkColors).strip(leading = false).indent(2) & "\n}\n"
