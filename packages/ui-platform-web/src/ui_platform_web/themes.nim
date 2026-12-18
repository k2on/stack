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

proc declarations(t, over: Theme): seq[string] =
  ## A theme's light colors, and the type that differs from what it is over: the platform's defaults for the
  ## default theme, the default theme for the others (whose variables it still sets on :root).
  # a theme with no colors of its own leaves the page the browser's (normal: light, as a page with no theme is)
  if t.colored: result.add "color-scheme: " & (if t.followsSystem: "light dark" elif t.isDark: "dark" else: "light")
  elif over.colored: result.add "color-scheme: normal"
  result.add colors(t.light, [over.light, over.dark])
  let under = typeVars(over)
  for i, v in typeVars(t):
    if v != under[i]: result.add v

proc stylesheet*(themes: Themes): string =
  ## The themes as CSS variables: the default's on :root, and each one's for an element showing it (its
  ## theme-name class, from .theme) and for the page holding that element, so the page's colors follow; the dark
  ## colors under prefers-color-scheme, so the browser switches them live.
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
