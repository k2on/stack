## Renders views as HTML.
import std/[options, strutils]
import ui

proc escapeHtml*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"))

proc primitives*(view: View, render: Render): Option[string] =
  proc children(): string =
    for c in view.children: result.add render(c)
  case view.kind
  of "text":
    let style = if view.has("size"): " style=\"font-size:" & $parseInt(view.prop("size")) & "px\"" else: ""
    some("<span" & style & ">" & escapeHtml(view.prop("value")) & "</span>")
  of "vstack": some("<div style=\"display:flex;flex-direction:column\">" & children() & "</div>")
  of "hstack": some("<div style=\"display:flex;flex-direction:row\">" & children() & "</div>")
  else: none(string)

proc html*(view: View): string = render([Rule(primitives)], view)
