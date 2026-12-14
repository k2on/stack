## Renders views as HTML, styled by a theme's CSS variables (see `themeHead`).
import std/[options, sequtils, strutils]
import ui

proc escapeHtml*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"))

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
  of "monospaced": "ui-monospace,SFMono-Regular,Menlo,Consolas,monospace"
  of "serif": "ui-serif,Georgia,serif"
  of "rounded": "ui-rounded,system-ui,sans-serif"
  else: "system-ui,sans-serif"

proc colorFallback(role: string): string =
  ## The CSS system color for a role, for pages without a theme; these follow light and dark mode too.
  case role
  of "secondary": "GrayText"
  of "accent": "LinkText"
  of "surface": "Canvas"
  else: "CanvasText"

proc css*(view: View): string =
  ## CSS for the view's modifiers that ui declares. Values come from the theme's variables, with the platform's
  ## defaults when a page has no theme. Inherited modifiers are CSS properties that inherit too, so they reach
  ## everything inside. Sizes are in rem, so they follow the reader's text size.
  var parts: seq[string]
  for m in view.modifiers:
    case m.name
    of "font":
      let style = m.prop("style")
      let f = fontStyle(style)
      parts.add "font-size:var(--stack-" & style & "-size," & rem(f.size) & ");font-weight:var(--stack-" & style &
        "-weight," & $f.weight & ");font-family:var(--stack-" & style & "-face,inherit);margin:0"
    of "fontDesign": parts.add "font-family:" & fontFamily(m.prop("design"))
    of "foregroundStyle":
      let role = m.prop("color")
      parts.add "color:var(--stack-" & role & "," & colorFallback(role) & ")"
    of "background":
      let role = m.prop("color")
      parts.add "background:var(--stack-" & role & "," & colorFallback(role) & ")"
    else: discard
  parts.join(";")

proc style*(view: View, base = ""): string =
  ## The style attribute for an element showing this view: base CSS, then its modifiers'.
  let all = [base, css(view)].filterIt(it != "").join(";")
  if all == "": "" else: " style=\"" & all & "\""

proc primitives*(view: View, render: Render): Option[string] =
  proc children(): string =
    for c in view.children: result.add render(c)
  case view.kind
  of "text":
    # text with a font style is the matching element: largeTitle is <h1>, title <h2>, body <p>, caption <small>
    let font = view.getModifier("font")
    let tag = if font.isSome: fontStyle(font.get.prop("style")).tag else: "span"
    some("<" & tag & style(view) & ">" & escapeHtml(view.prop("value")) & "</" & tag & ">")
  of "vstack": some("<div" & style(view, "display:flex;flex-direction:column") & ">" & children() & "</div>")
  of "hstack": some("<div" & style(view, "display:flex;flex-direction:row") & ">" & children() & "</div>")
  else: none(string)

proc html*(view: View): string = render([Rule(primitives)], view)

# ---- themes ----

proc colors(p: Palette): string =
  for role in ColorRole: result.add ";--stack-" & $role & ":" & p.colorOf(role)

proc declarations(t: Theme): string =
  ## A theme's type and light colors as CSS variables. Every variable is set, so switching theme leaves nothing of
  ## the last one.
  result = "color-scheme:" & (if t.adapts: "light dark" elif t.isDark: "dark" else: "light") & ";--stack-design:" & fontFamily($t.design)
  result.add colors(t.light)
  for style in TextStyle:
    let base = fontStyle($style)
    let tok = t.typeToken(style)
    result.add ";--stack-" & $style & "-size:" & rem(if tok.size > 0: tok.size else: base.size)
    result.add ";--stack-" & $style & "-weight:" & $(if tok.weight > 0: tok.weight else: base.weight)
    # initial leaves the variable unset, so text keeps the font around it
    result.add ";--stack-" & $style & "-face:" & (if tok.face != "": "\"" & tok.face & "\"" else: "initial")

proc stylesheet*(themes: Themes): string =
  ## The themes as CSS: variables for the default on :root and for each other one under its data-theme, with the
  ## dark colors under prefers-color-scheme, so the browser switches them live.
  check(themes)
  for i, t in all(themes):
    let sel = if i == 0: ":root" else: ":root[data-theme=\"" & t.name & "\"]"
    result.add sel & "{" & declarations(t) & "}"
    if t.adapts: result.add "@media (prefers-color-scheme:dark){" & sel & "{" & colors(t.dark)[1 .. ^1] & "}}"
  result.add "body{margin:0;color:var(--stack-primary);background:var(--stack-surface);font-family:var(--stack-design)}" &
    "a{color:var(--stack-accent)}"

proc themeHead*(themes: Themes): string =
  ## What a page needs for the theme: its stylesheet and, for a switchable theme, a script that applies the theme
  ## the reader chose before the page shows, and globalThis.stackTheme.select(name) to switch (saved for next time).
  result = "<style>" & stylesheet(themes) & "</style>"
  if themes.options.len > 0:
    result.add "<script>globalThis.stackTheme={select(n){localStorage.setItem(\"stack.theme\",n);" &
      "document.documentElement.dataset.theme=n},current(){return localStorage.getItem(\"stack.theme\")||" &
      "\"" & themes.default.name & "\"}};document.documentElement.dataset.theme=stackTheme.current()</script>"
