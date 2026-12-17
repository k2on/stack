## codeBlock(code, language): a <pre> of a <code>, each run a span of its kind's class, colored when the page is
## written, so without JavaScript too, on a faint tint, padded, as wide as it can be. A long line wraps, as
## SwiftUI's Text does. The colors are the standard
## theme's, after Tonsky's Alabaster, but comments red: light and dark, by the page's color scheme.
import ui, ui/highlight
import ../common

proc html*(view: View, render: Render): string =
  var runs = ""
  for t in highlight(view.prop("code"), view.prop("language")):
    runs.add(if t.kind == plain: escapeHtml(t.text)
             else: "<span class=\"syntax-" & $t.kind & "\">" & escapeHtml(t.text) & "</span>")
  element("pre", view, "<code>" & runs & "</code>", "codeBlock")

proc css*(): Css = @[
  # on a tint of whatever is behind it, as shadcn's, padded, as wide as it can be
  ("", @["margin: 0", "font-family: " & fontFamily("monospaced"), "white-space: pre-wrap", "padding: 1rem",
         "align-self: stretch", "box-sizing: border-box",
         "background: light-dark(rgba(0, 0, 0, 0.03), rgba(255, 255, 255, 0.05))"]),
  (" code", @["font: inherit"]),
  (" .syntax-constant", @["color: light-dark(#448c27, #95cb82)"]),
  (" .syntax-comment", @["color: light-dark(#b3261e, #ff7b72)"]),
  (" .syntax-definition", @["color: light-dark(#325cc0, #71ade7)"]),
  (" .syntax-punctuation", @["color: light-dark(#777777, #8b949e)"])]
