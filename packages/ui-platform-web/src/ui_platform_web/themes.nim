## The themes as CSS variables, which the classes of primitives and modifiers use.
import std/[sequtils, strutils]
import ui
import common

proc ruleSet(selector: string, declarations: openArray[string]): string =
  selector & " {\n" & declarations.mapIt("  " & it & ";\n").join("") & "}\n"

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
