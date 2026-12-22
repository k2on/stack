## Renders views as HTML with classes (see `stylesheet`), styled by a theme's CSS variables. Each primitive and
## modifier is a file in ui_platform_web/primitives or ui_platform_web/modifiers, named as in ui, with its CSS and,
## for a primitive drawn other than as a div of its children, its HTML. A modifier is a class of its name and value
## (font-title), so it needs only its CSS.
import std/strutils
import ui
import ui_platform_web/[common, pretty, symbols, themes]
export common, pretty.pretty, symbols, themes.stylesheet

importFolder("ui_platform_web/primitives")
importFolder("ui_platform_web/modifiers")

let rules*: seq[Rule] = eachFile("ui_platform_web/primitives", (kind, Html(when compiles(file.html): file.html else: box)))
  ## How ui's primitives are drawn.

proc html*(view: View): string = render(rules, view)

# ---- stylesheets ----

proc classRules(): seq[ClassRule] =
  ## Every class views render with: the class, the selector of a rule for it, and the rule's declarations.
  for (kind, css) in eachFile("ui_platform_web/primitives", (kind, when compiles(file.css): file.css() else: default(Css))):
    for (suffix, declarations) in css: result.add (kind, "." & kind & suffix, declarations)
  for (kind, css) in eachFile("ui_platform_web/modifiers", (kind, file.css())):
    for (value, declarations) in css: result.add (kind & "-" & value, "." & kind & "-" & value, declarations)

type CssFor = proc (value: string): ClassCss {.nimcall.}

proc stylesheet*(used: openArray[string]): seq[CssRule] =
  ## The rules for the classes views render with (see `attributes`) that are in `used`. Values come from the
  ## theme's variables, with the platform's defaults when a page has no theme. Inherited modifiers are CSS
  ## properties that inherit too, so they reach everything inside. Sizes are in rem, so they follow the reader's
  ## text size.
  for (name, selector, declarations) in classRules():
    if name in used: result.add cssRule(selector, declarations)
  # modifiers whose values can be anything (padding's lengths) make the rules for the classes used
  for (kind, cssFor) in eachFile("ui_platform_web/modifiers",
                                 (kind, CssFor(when compiles(file.cssFor("")): file.cssFor else: nil))):
    if cssFor == nil: continue
    for name in used:
      if name == kind or name.startsWith(kind & "-"):
        for (selector, declarations) in cssFor(name[kind.len .. ^1].strip(trailing = false, chars = {'-'})):
          result.add cssRule(selector.replace("$", "." & name), declarations)

proc stylesheet*(): seq[CssRule] =
  ## The rules for every class, for HTML that isn't known ahead, e.g. views rendered as the app runs.
  for (_, selector, declarations) in classRules(): result.add cssRule(selector, declarations)

proc classesIn*(html: string): seq[string] =
  ## The class names used in rendered HTML, each once, so a page's stylesheet can have just those.
  var i = html.find(" class=\"")
  while i >= 0:
    let start = i + " class=\"".len
    let stop = html.find('"', start)
    for name in html[start ..< stop].splitWhitespace:
      if name notin result: result.add name
    i = html.find(" class=\"", stop)

const flexible = ".picker:not(.fixedSize), .hstack:has(> .spacer), [class*='frame-winfinity'], " &
                 ":not(.fixedSize):has(.hstack > .spacer, .picker:not(.fixedSize), [class*='frame-winfinity'])"
  ## Views that take the width they're given: a picker, a row with a spacer, a frame as wide as there's room for,
  ## and anything with one of those in it.

proc pageStylesheet*(): seq[CssRule] =
  ## A whole page's look: the theme's colors and design for its body and links, or the browser's where it sets none.
  @[cssRule("body", ["margin: 0", "color: var(--primary, CanvasText)", "background: var(--surface, Canvas)",
                   "font-family: var(--design)"]),
    cssRule("a", ["color: var(--accent, LinkText)"]),
    # the page is a window: it centers what it shows, as SwiftUI centers a window's view
    cssRule("main", ["display: flex", "flex-direction: column", "align-items: center", "justify-content: center",
                     "min-height: 100vh"]),
    # a view with something flexible in it (a spacer, a picker) takes the width a column gives it, or a row's
    # spare room, as in SwiftUI
    cssRule(":is(.vstack, .frame, main) > :is(" & flexible & ")", ["align-self: stretch"]),
    cssRule(".hstack > :is(" & flexible & ")", ["flex-grow: 1"]),
    # a picker takes a row's spare room before a spacer does, as on macOS
    cssRule(".hstack:has(> .picker:not(.fixedSize)) > .spacer", ["flex-grow: 0"])]