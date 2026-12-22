## What the web platform's primitives and modifiers share, and the only part of the platform a modifier's file
## needs: escaping, CSS, a modifier's class by its name and values, and the type and color defaults. Drawing views
## is common's.
import std/[sequtils, strutils]
import ui

proc escapeHtml*(s: string): string = s.multiReplace(("&", "&amp;"), ("<", "&lt;"), (">", "&gt;"))
proc escapeAttribute*(s: string): string = escapeHtml(s).replace("\"", "&quot;")

type
  Render* = proc (view: View): string
    ## The HTML for a view inside the one being drawn.
  Box* = tuple[classes: seq[string], before: string]
    ## What a modifier that is a box of its own around its view (a frame, a toolbar) draws: the box's classes of
    ## its own, before the classes of it and the modifiers after it, and the HTML in it before the view.
  Html* = proc (view: View, render: Render): string
    ## The HTML for a view, given how to draw the views inside it.
  Rule* = tuple[kind: string, html: Html]
    ## How to draw one kind of view. A package that declares primitives gives a rule for each.
  Css* = seq[(string, seq[string])]
    ## A part's CSS: for a primitive, (what follows its class in the selector, declarations), "" for the class
    ## itself; for a modifier, (a value, the declarations for its class).
  ClassRule* = tuple[class, selector: string, declarations: seq[string]]
  ClassCss* = seq[(string, seq[string])]
    ## The CSS for one class of a modifier whose values can be anything (padding's lengths): (a selector, with $
    ## for the class's, declarations).
    ## A CSS rule for a class views render with; a page's stylesheet has those of the classes it uses.
  CssRule* = object
    ## A CSS rule as data, until a page is written: a stylesheet is a seq of them, so two are the same rule when
    ## they are equal, and a rule can be restyled (see router_platform_web's switches) by its selector.
    within*: seq[string]       ## the at-rules it is in, outermost first: @media (max-width: 40rem)
    selector*: string          ## or a keyframe's step: to
    declarations*: seq[string]
    spread*: bool              ## written apart, a declaration a line, as a theme's many variables are

proc cssRule*(selector: string, declarations: openArray[string], within: openArray[string] = [],
              spread = false): CssRule =
  CssRule(within: @within, selector: selector, declarations: @declarations, spread: spread)

proc parsedCss*(selector: string, declarations: openArray[string]): CssRule =
  ## A rule whose selector may start in at-rules, each with its {, as a part's CSS writes one:
  ## "@media (max-width: 40rem) { $ > x" is $ > x inside the media query; "@keyframes name { to" a keyframe.
  if not (selector.startsWith("@") and '{' in selector): return cssRule(selector, declarations)
  let parts = selector.split('{')
  cssRule(parts[^1].strip, declarations, parts[0 ..< ^1].mapIt(it.strip))

proc `$`*(r: CssRule): string =
  ## The rule as CSS: on a line, in its at-rules; spread, apart, a declaration a line, its at-rules around it.
  if not r.spread:
    return r.within.mapIt(it & " { ").join("") & r.selector & " { " & r.declarations.join("; ") & " }" &
      " }".repeat(r.within.len) & "\n"
  var body = r.selector & " {\n" & r.declarations.mapIt("  " & it & ";\n").join("") & "}"
  for i in countdown(r.within.high, 0): body = r.within[i] & " {\n" & body.indent(2) & "\n}"
  "\n" & body & "\n"

proc `$`*(rules: seq[CssRule]): string =
  ## A stylesheet: its rules as CSS, in order.
  for r in rules: result.add $r

proc plainClass*(m: Modifier): string =
  ## A modifier's class as most have it: its name and values, font-title or theme-mono; its name alone for one given
  ## no props, padding(); "" for one whose values are "", the default theme. A modifier whose class is otherwise
  ## says so in its own file, with a `class` proc (frame's, screenshot's).
  let values = m.props.mapIt($it[1]).filterIt(it != "")
  if values.len > 0: m.name & "-" & values.join("-") elif m.props.len == 0: m.name else: ""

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
  of "separator": "color-mix(in srgb, CanvasText 15%, Canvas)"
  of "secondarySurface": "color-mix(in srgb, CanvasText 5%, Canvas)"
  of "selection": "color-mix(in srgb, CanvasText 12%, Canvas)"
  of "bar": "Canvas"
  else: "CanvasText"

const compactWidth* = "(max-width: 40rem)"
  ## A compact window, as SwiftUI's compact size class: a phone's, or a narrow one.

proc media*(context: Context): string =
  ## The media query where a theme's variant for the context applies.
  result = case context
           of Context.compact: compactWidth

proc styleVar*(part: string, state: State, property: string): string =
  ## The CSS variable a theme's style for the part in the state sets a property in: --sidebar-row-selected-background.
  "--" & part.replace('.', '-') & (if state == normal: "" else: "-" & $state) & "-" & property

proc styled*(part: string, state: State, declarations: openArray[(string, string, string)]): seq[string] =
  ## Declarations of a part's CSS that its theme's style sets (see themes), each (CSS property, the style's
  ## property, the web's own value): "background: var(--sidebar-background, none)". In a state but normal, the
  ## normal style's value where the state's has none.
  for (css, property, own) in declarations:
    let fallback = if state == normal: own else: "var(" & styleVar(part, normal, property) & ", " & own & ")"
    result.add css & ": var(" & styleVar(part, state, property) & ", " & fallback & ")"
