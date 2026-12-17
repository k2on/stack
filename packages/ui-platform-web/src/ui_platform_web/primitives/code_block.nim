## codeBlock(code, language): a <pre> of a <code>, each run a span of its kind's class, colored when the page is
## written, so without JavaScript too. A long line wraps, as SwiftUI's Text does. The colors are the standard
## theme's: light and dark, by the page's color scheme.
import ui, ui/highlight
import ../common

proc html*(view: View, render: Render): string =
  var runs = ""
  for t in highlight(view.prop("code"), view.prop("language")):
    runs.add(if t.kind == plain: escapeHtml(t.text)
             else: "<span class=\"syntax-" & $t.kind & "\">" & escapeHtml(t.text) & "</span>")
  element("pre", view, "<code>" & runs & "</code>", "codeBlock")

proc css*(): Css = @[
  ("", @["margin: 0", "font-family: " & fontFamily("monospaced"), "white-space: pre-wrap"]),
  (" code", @["font: inherit"]),
  (" .syntax-keyword", @["color: light-dark(#cf222e, #ff7b72)"]),
  (" .syntax-str", @["color: light-dark(#0a3069, #a5d6ff)"]),
  (" .syntax-comment", @["color: light-dark(#6e7781, #8b949e)"]),
  (" .syntax-number", @["color: light-dark(#0550ae, #79c0ff)"]),
  (" .syntax-typ", @["color: light-dark(#8250df, #d2a8ff)"])]
