## The router on the web. Natively, it writes each route as an HTML file. Compiled to JavaScript (nim js), `start`
## turns those pages into a single-page app: links and back/forward render the route in place, and every
## navigation goes through the shared fact log, which devtools can read.
import std/strutils
import data, ui, ui_platform_web, router
import router_platform_web/paths
export paths.file

# how the router's views are drawn, a file each as in router
importFolder("router_platform_web/primitives")

proc routerRules(source: string, db: Db): seq[Rule] =
  ## How the router's views are drawn on the page at source, with the router's state in the data.
  eachFile("router_platform_web/primitives", file.html(source, db))

proc routerStylesheet(): string =
  ## The rules for the router's views: each file's, with $ for the view's class, so they can style what's around
  ## it too (a toolbar on a splitView). A selector after an at-rule and a {, as "@media (...) { $ > x", is the rule
  ## inside it.
  for (kind, css) in eachFile("router_platform_web/primitives",
                              (kind, when compiles(file.css): file.css() else: default(ClassCss))):
    for (selector, declarations) in css:
      let s = selector.replace("$", "." & kind)
      let open = s.find('{')
      if s.startsWith("@") and open >= 0:
        result.add s[0 ..< open] & "{ " & rule(s[open + 1 .. ^1].strip, declarations).strip & " }\n"
      else: result.add rule(s, declarations)

proc documentTitle*(router: Router, page: Page, db: Db, site: string): string =
  ## The page's <title>: its navigationTitle, else its name, and the site's after it; the site's alone where they're
  ## the same, or for the index.
  var name = navigationTitle(router.show(page, db))
  if name == "": name = page.path.strip(chars = {'/'})
  if name == "" or name == site: site elif site == "": name else: name & " · " & site

proc html*(router: Router, page: Page, db: Db): string =
  ## The page as the data has it, in the router's layout.
  render(routerRules(page.path, db) & rules, router.show(page, db))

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
      "  <title>" & escapeHtml(documentTitle(router, page, Db(), site)) & "</title>\n" &
      "  <style>" & style & "  </style>\n" &
      "</head>\n<body>\n" & pretty("<main>" & html(router, page, Db()) & "</main>", 1) & "\n" &
      (if script == "": "" else: "  <script src=\"" & up(page.path) & script & "\"></script>\n") &
      "</body>\n</html>\n"

  proc writePages(router: Router, dir, site, themeCss, script: string) =
    ## Each page with the rules for the classes it uses; in the app, which shows every page in place, the classes
    ## any page uses.
    var siteClasses: seq[string]
    for page in router.pages:
      for c in classesIn(html(router, page, Db())):
        if c notin siteClasses: siteClasses.add c
    for page in router.pages:
      let used = if script == "": classesIn(html(router, page, Db())) else: siteClasses
      let path = dir / file(page.path)
      createDir(parentDir(path))
      writeFile(path, document(router, page, site, pageStylesheet() & routerStylesheet() & stylesheet(used) & themeCss, script))

  proc write*(router: Router, dir: string, theme: Themes = standard, title = "") =
    ## Static pages, with plain links between them, styled by the theme or themes; title is the site's.
    writePages(router, dir, title, stylesheet(theme), "")

  proc writeSpa*(router: Router, dir: string, theme: Themes = standard, title = "") =
    ## Pages that load app.js, the app compiled with nim js, which calls start.
    writePages(router, dir, title, stylesheet(theme), "app.js")

else:
  import std/options
  include router_platform_web/spa
