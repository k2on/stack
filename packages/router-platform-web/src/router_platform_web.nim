## The router on the web. Natively, it writes each route as an HTML file. Compiled to JavaScript (nim js), `start`
## turns those pages into a single-page app: links and back/forward render the route in place, and every
## navigation goes through the shared fact log, which devtools can read.
import std/[sequtils, strutils]
import data, ui, ui_platform_web, router
import router_platform_web/[paths, switches]
export paths.file

# how the router's views are drawn, a file each as in router
importFolder("router_platform_web/primitives")

proc routerRules(source: string, db: Db): seq[Rule] =
  ## How the router's views are drawn on the page at source, with the router's state in the data.
  eachFile("router_platform_web/primitives", file.html(source, db))

proc routerStylesheet(): seq[CssRule] =
  ## The rules for the router's views: each file's, with $ for the view's class, so they can style what's around
  ## it too (a toolbar on a splitView). A selector after at-rules, each with its {, as "@media (...) { $ > x", is the
  ## rule inside them; "@keyframes name { to" is a keyframe (see parsedCss).
  for (kind, css) in eachFile("router_platform_web/primitives",
                              (kind, when compiles(file.css): file.css() else: default(ClassCss))):
    for (selector, declarations) in css: result.add parsedCss(selector.replace("$", "." & kind), declarations)

proc documentTitle*(router: Router, page: Page, db: Db, site: string): string =
  ## The page's <title>: its navigationTitle, else its name, and the site's after it; the site's alone where they're
  ## the same, or for the index.
  var name = navigationTitle(router.show(page, db))
  if name == "": name = page.path.strip(chars = {'/'})
  if name == "" or name == site: site elif site == "": name else: name & " · " & site

proc switched(router: Router, page: Page, db: Db): Switched =
  ## The page as the data has it, drawn so CSS follows its controls (see switches).
  switched(proc (d: Db): View = router.show(page, d), db)

proc html*(view: View, source: string): string =
  ## The view's HTML as on the page at source, with the router's views drawn too.
  render(routerRules(source, Db()) & rules, view)

proc shownHtml*(router: Router, page: Page, db: Db): string =
  ## The page as the data has it and nothing more: what the app draws, as it draws each change itself, without
  ## the other states a page without it holds for CSS to switch to (see switches), which would be the page drawn
  ## once for each.
  render(routerRules(page.path, db) & rules, router.show(page, db))

proc html*(router: Router, page: Page, db: Db): string =
  ## The page as the data has it, in the router's layout, drawn so CSS follows its controls (see switches): the
  ## same with JavaScript, which draws it as the data changes, and without, whose page is this one.
  render(routerRules(page.path, db) & rules, switched(router, page, db).view)

when not defined(js):
  import std/os

  type Drawn* = object
    ## A page drawn once, with what its document needs: its title, its HTML, which CSS switches between the states
    ## its controls set (see switches), and the classes it uses in any of them.
    page*: Page
    title*: string
    html*: string
    classes*: seq[string]
    switched: Switched

  proc drawn*(router: Router, page: Page, site: string): Drawn =
    ## The page as it opens, drawn once.
    let db = page.opened
    let s = switched(router, page, db)
    let html = render(routerRules(page.path, db) & rules, s.view)
    var classes = classesIn(html)
    for c in s.classes:
      if c notin classes: classes.add c
    Drawn(page: page, title: documentTitle(router, page, db, site), html: html, classes: classes, switched: s)

  proc switching*(d: Drawn, css: seq[CssRule]): seq[CssRule] =
    ## The rules that switch the page's controls, from the rest of its stylesheet.
    stylesheet(d.switched, css)

  proc stylesheet*(classes: seq[string], themes: Themes): seq[CssRule] =
    ## A page's rules: the page's own, the router's views', those of the classes it uses, and the themes'.
    pageStylesheet() & routerStylesheet() & ui_platform_web.stylesheet(classes) & stylesheet(themes)

  proc document*(d: Drawn, site: string, css: seq[CssRule], script: string): string =
    ## The page as a whole HTML document, indented to read, with its stylesheet, and the script, if any.
    var style = "\n"
    for line in ($css).strip(leading = false).splitLines: style.add (if line == "": "\n" else: "    " & line & "\n")
    "<!DOCTYPE html>\n<html lang=\"en\">\n<head>\n" &
      "  <meta charset=\"utf-8\">\n" &
      "  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n" &
      "  <meta name=\"application-name\" content=\"" & escapeAttribute(site) & "\">\n" &
      "  <title>" & escapeHtml(d.title) & "</title>\n" &
      "  <style>" & style & "  </style>\n" &
      "</head>\n<body>\n" & pretty("<main>" & d.html & "</main>", 1) & "\n" &
      (if script == "": "" else: "  <script src=\"" & up(d.page.path) & script & "\"></script>\n") &
      "</body>\n</html>\n"

  proc pages*(router: Router, themes: Themes, site: string): seq[(string, string)] =
    ## Plain pages, with plain links between them: each with the rules of the classes it uses, and those that
    ## switch its controls without JavaScript. Each is its file's path, under the site's folder, and its text.
    for d in router.pages.mapIt(drawn(router, it, site)):
      let css = stylesheet(d.classes, themes)
      result.add (file(d.page.path), document(d, site, css & d.switching(css), ""))

  proc spa*(router: Router, themes: Themes, site: string): seq[(string, string)] =
    ## Pages that load app.js, the app compiled with nim js, which shows every page in place: so each has every
    ## page's rules, and the rules that switch every page's controls, each once.
    let all = router.pages.mapIt(drawn(router, it, site))
    var classes: seq[string]
    for d in all:
      for c in d.classes:
        if c notin classes: classes.add c
    let css = stylesheet(classes, themes)
    var switching: seq[CssRule]
    for d in all: switching.add d.switching(css)
    let shared = css & switching.deduplicate
    for d in all: result.add (file(d.page.path), document(d, site, shared, "app.js"))

  proc write*(router: Router, dir: string, theme = Themes(), title = "") =
    ## Static pages, with plain links between them, styled by the theme or themes; title is the site's.
    for (path, text) in pages(router, theme, title):
      createDir(parentDir(dir / path))
      writeFile(dir / path, text)

  proc writeSpa*(router: Router, dir: string, theme = Themes(), title = "") =
    ## Pages that load app.js, the app compiled with nim js, which calls start.
    for (path, text) in spa(router, theme, title):
      createDir(parentDir(dir / path))
      writeFile(dir / path, text)

else:
  import std/options
  include router_platform_web/spa
