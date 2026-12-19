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

proc routerStylesheet(): string =
  ## The rules for the router's views: each file's, with $ for the view's class, so they can style what's around
  ## it too (a toolbar on a splitView). A selector after at-rules, each with its {, as "@media (...) { $ > x", is the
  ## rule inside them; "@keyframes name { to" is a keyframe.
  for (kind, css) in eachFile("router_platform_web/primitives",
                              (kind, when compiles(file.css): file.css() else: default(ClassCss))):
    for (selector, declarations) in css:
      let s = selector.replace("$", "." & kind)
      if s.startsWith("@") and '{' in s:
        let parts = s.split('{')
        result.add parts[0 ..< ^1].mapIt(it.strip & " { ").join("") & rule(parts[^1].strip, declarations).strip &
          " }".repeat(parts.len - 1) & "\n"
      else: result.add rule(s, declarations)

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

  proc document(router: Router, page: Page, site, css, script: string): string =
    ## The page as a whole HTML document, indented to read.
    var style = "\n"
    for line in css.strip(leading = false).splitLines: style.add (if line == "": "\n" else: "    " & line & "\n")
    "<!DOCTYPE html>\n<html lang=\"en\">\n<head>\n" &
      "  <meta charset=\"utf-8\">\n" &
      "  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n" &
      "  <meta name=\"application-name\" content=\"" & escapeAttribute(site) & "\">\n" &
      "  <title>" & escapeHtml(documentTitle(router, page, page.opened, site)) & "</title>\n" &
      "  <style>" & style & "  </style>\n" &
      "</head>\n<body>\n" & pretty("<main>" & html(router, page, page.opened) & "</main>", 1) & "\n" &
      (if script == "": "" else: "  <script src=\"" & up(page.path) & script & "\"></script>\n") &
      "</body>\n</html>\n"

  proc writePages(router: Router, dir, site, themeCss, script: string) =
    ## Each page with the rules for the classes it uses and those its controls switch to (see switches), and the
    ## rules that switch them; in the app, which shows every page in place, any page's.
    proc classes(page: Page): seq[string] =
      result = classesIn(html(router, page, page.opened))
      for c in switched(router, page, page.opened).classes:
        if c notin result: result.add c
    proc switching(page: Page, css: string): string =
      stylesheet(switched(router, page, page.opened), css)
    var siteClasses: seq[string]
    for page in router.pages:
      for c in classes(page):
        if c notin siteClasses: siteClasses.add c
    let siteCss = pageStylesheet() & routerStylesheet() & stylesheet(siteClasses) & themeCss
    var siteSwitching: seq[string]  # each rule once, an at-rule's block whole
    for page in router.pages:
      var rule = ""
      var depth = 0
      for line in switching(page, siteCss).splitLines:
        if line == "": continue
        rule.add line & "\n"
        depth += line.count('{') - line.count('}')
        if depth == 0:
          if rule notin siteSwitching: siteSwitching.add rule
          rule = ""
    for page in router.pages:
      let css = if script == "": pageStylesheet() & routerStylesheet() & stylesheet(classes(page)) & themeCss
                else: siteCss
      let switches = if script == "": switching(page, css) else: siteSwitching.join("")
      let path = dir / file(page.path)
      createDir(parentDir(path))
      writeFile(path, document(router, page, site, css & switches, script))

  proc write*(router: Router, dir: string, theme = Themes(), title = "") =
    ## Static pages, with plain links between them, styled by the theme or themes; title is the site's.
    writePages(router, dir, title, stylesheet(theme), "")

  proc writeSpa*(router: Router, dir: string, theme = Themes(), title = "") =
    ## Pages that load app.js, the app compiled with nim js, which calls start.
    writePages(router, dir, title, stylesheet(theme), "app.js")

else:
  import std/options
  include router_platform_web/spa
