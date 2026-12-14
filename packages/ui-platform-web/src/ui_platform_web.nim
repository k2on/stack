## Renders views as HTML with classes (see `stylesheet`), styled by a theme's CSS variables. One file each in
## ui_platform_web/primitives and ui_platform_web/modifiers, as in ui.
import std/[options, strutils]
import ui
import ui_platform_web/[common, attributes, pretty, themes]
import ui_platform_web/primitives/[text, vstack, hstack, spacer, picker]
export common.escapeHtml, common.escapeAttribute, common.fontStyle, common.fontFamily, attributes.attributes,
  pretty.pretty, themes.stylesheet

const rules = [textHtml, vstackHtml, hstackHtml, spacerHtml, pickerHtml]

proc primitives*(view: View, render: Render): Option[string] =
  ## ui's own primitives.
  for rule in rules:
    let html = rule(view, render)
    if html.isSome: return html

proc html*(view: View): string = render([Rule(primitives)], view)

# ---- stylesheets ----

proc classRules(): seq[ClassRule] = vstackCss() & hstackCss() & spacerCss() & pickerCss() & modifierCss()
  ## Every class views render with: the class, the selector of a rule for it, and the rule's declarations.

proc stylesheet*(used: openArray[string]): string =
  ## The rules for the classes views render with (see `attributes`) that are in `used`. Values come from the
  ## theme's variables, with the platform's defaults when a page has no theme. Inherited modifiers are CSS
  ## properties that inherit too, so they reach everything inside. Sizes are in rem, so they follow the reader's
  ## text size.
  for (name, selector, declarations) in classRules():
    if name in used: result.add rule(selector, declarations)

proc stylesheet*(): string =
  ## The rules for every class, for HTML that isn't known ahead, e.g. views rendered as the app runs.
  for (_, selector, declarations) in classRules(): result.add rule(selector, declarations)

proc classesIn*(html: string): seq[string] =
  ## The class names used in rendered HTML, each once, so a page's stylesheet can have just those.
  var i = html.find(" class=\"")
  while i >= 0:
    let start = i + " class=\"".len
    let stop = html.find('"', start)
    for name in html[start ..< stop].splitWhitespace:
      if name notin result: result.add name
    i = html.find(" class=\"", stop)

proc pageStylesheet*(): string =
  ## A whole page's look: the theme's colors and design for its body and links, or the browser's where it sets none.
  rule("body", ["margin: 0", "color: var(--primary, CanvasText)", "background: var(--surface, Canvas)",
                "font-family: var(--design)"]) &
    rule("a", ["color: var(--accent, LinkText)"])
