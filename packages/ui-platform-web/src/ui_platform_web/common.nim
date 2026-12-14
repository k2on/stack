## What the web platform's primitives and modifiers share: escaping, CSS rules, and the type and color defaults.
import std/strutils

proc escapeHtml*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"))
proc escapeAttribute*(s: string): string = escapeHtml(s).replace("\"", "&quot;")

type
  ClassRule* = tuple[class, selector: string, declarations: seq[string]]
    ## A CSS rule for a class views render with; a page's stylesheet has those of the classes it uses.
  HtmlAttribute* = tuple[name, value: string]
    ## An attribute a modifier puts on its view's element; classes are joined into one class attribute.

proc rule*(selector: string, declarations: openArray[string]): string =
  selector & " { " & declarations.join("; ") & " }\n"

proc rem*(px: int): string =
  formatFloat(px / 16, ffDecimal, 4).strip(leading = false, chars = {'0'}).strip(leading = false, chars = {'.'}) & "rem"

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
  else: "CanvasText"
