## The router on the web. Natively, it writes each route as an HTML file. Compiled to JavaScript (nim js), `start`
## turns those pages into a single-page app: links and back/forward render the route in place, and every
## navigation goes through the shared fact log, which devtools can read.
import std/[options, strutils]
import ui, ui_platform_web, router

proc file*(path: string): string =
  let p = path.strip(trailing = false, chars = {'/'})
  (if p == "": "index" else: p) & ".html"

proc up(source: string): string = "../".repeat(file(source).count('/'))

proc links(source: string): Rule =
  result = proc (view: View, render: Render): Option[string] =
    if view.kind != "link": return none(string)
    some("<a href=\"" & up(source) & file(view.prop("to")) & "\"" & style(view) & ">" & render(view.children[0]) & "</a>")

proc html*(page: Page): string = render([links(page.path), Rule(primitives)], page.view)

when not defined(js):
  import std/os

  proc writeWith(router: Router, dir: string, wrap: proc (page: Page, body: string): string) =
    for page in router.pages:
      let path = dir / file(page.path)
      createDir(parentDir(path))
      writeFile(path, wrap(page, html(page)))

  proc writeStatic(router: Router, dir, head: string) =
    writeWith(router, dir, proc (page: Page, body: string): string = "<!DOCTYPE html>" & head & body)

  proc writeApp(router: Router, dir, head: string) =
    writeWith(router, dir, proc (page: Page, body: string): string =
      "<!DOCTYPE html>" & head & "<main>" & body & "</main><script src=\"" & up(page.path) & "app.js\"></script>")

  proc write*(router: Router, dir: string) = writeStatic(router, dir, "")
    ## Static pages, with plain links between them.
  proc write*(router: Router, dir: string, theme: Themes) = writeStatic(router, dir, themeHead(theme))
    ## Static pages styled by the theme, or themes.

  proc writeSpa*(router: Router, dir: string) = writeApp(router, dir, "")
    ## Pages that load app.js, the app compiled with nim js, which calls start.
  proc writeSpa*(router: Router, dir: string, theme: Themes) = writeApp(router, dir, themeHead(theme))
    ## Pages that load app.js, styled by the theme, or themes.

else:
  include spa
