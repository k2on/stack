## Renders views as HTML.
import std/[options, sequtils, strutils]
import ui

proc escapeHtml*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"))

type FontStyle = tuple[tag: string, size: int, weight: int]

proc fontStyle(style: string): FontStyle =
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

proc fontFamily(design: string): string =
  case design
  of "monospaced": "ui-monospace,SFMono-Regular,Menlo,Consolas,monospace"
  of "serif": "ui-serif,Georgia,serif"
  of "rounded": "ui-rounded,system-ui,sans-serif"
  else: "system-ui,sans-serif"

proc css*(view: View): string =
  ## CSS for the view's modifiers that ui declares. Inherited ones are CSS properties that inherit too, so they
  ## reach everything inside. Sizes are in rem, so they follow the reader's text size.
  var parts: seq[string]
  for m in view.modifiers:
    case m.name
    of "font":
      let f = fontStyle(m.prop("style"))
      parts.add "font-size:" & rem(f.size) & ";font-weight:" & $f.weight & ";margin:0"
    of "fontDesign": parts.add "font-family:" & fontFamily(m.prop("design"))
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

proc html*(view: View): string = render([Rule(primitives)], resolve(view))
