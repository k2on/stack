## The router on the web. Natively, it writes each route as an HTML file. Compiled to JavaScript (nim js), `start`
## turns those pages into a single-page app: links and back/forward render the route in place, and every
## navigation goes through the shared fact log, which devtools can read.
import std/[options, strutils]
import data, ui, ui_platform_web, router

proc file*(path: string): string =
  let p = path.strip(trailing = false, chars = {'/'})
  (if p == "": "index" else: p) & ".html"

proc up(source: string): string = "../".repeat(file(source).count('/'))

proc links(source: string): Rule =
  result = proc (view: View, render: Render): Option[string] =
    if view.kind != "link": return none(string)
    some("<a href=\"" & up(source) & file(view.prop("to")) & "\"" & attributes(view) & ">" & render(view.children[0]) & "</a>")

proc html*(router: Router, page: Page, db: Db): string =
  ## The page as the data has it, in the router's layout.
  render([links(page.path), Rule(primitives)], router.show(page, db))

when not defined(js):
  import std/os

  proc title(page: Page, site: string): string =
    ## The page's title: the site's for the index, else the page's name and the site's.
    let name = page.path.strip(chars = {'/'})
    if name == "": site elif site == "": name else: name & " · " & site

  proc document(router: Router, page: Page, site, css, script: string): string =
    ## The page as a whole HTML document, indented to read.
    var style = "\n"
    for line in css.strip(leading = false).splitLines: style.add (if line == "": "\n" else: "    " & line & "\n")
    "<!DOCTYPE html>\n<html lang=\"en\">\n<head>\n" &
      "  <meta charset=\"utf-8\">\n" &
      "  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1\">\n" &
      "  <title>" & escapeHtml(title(page, site)) & "</title>\n" &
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
      writeFile(path, document(router, page, site, pageStylesheet() & stylesheet(used) & themeCss, script))

  proc write*(router: Router, dir: string, title = "") = writePages(router, dir, title, "", "")
    ## Static pages, with plain links between them; title is the site's.
  proc write*(router: Router, dir: string, theme: Themes, title = "") =
    writePages(router, dir, title, stylesheet(theme), "")
    ## Static pages styled by the theme, or themes.

  proc writeSpa*(router: Router, dir: string, title = "") = writePages(router, dir, title, "", "app.js")
    ## Pages that load app.js, the app compiled with nim js, which calls start.
  proc writeSpa*(router: Router, dir: string, theme: Themes, title = "") =
    writePages(router, dir, title, stylesheet(theme), "app.js")
    ## Pages that load app.js, styled by the theme, or themes.

else:
  include spa
