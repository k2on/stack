## The docs site. Natively it writes the pages to build/docs; compiled with nim js it is their app.js.
##   nim r docs/src/main.nim
##   nim js -d:release -o:build/docs/app.js docs/src/main.nim
import router, router_platform_web, ui
import routes, primitive_pages

routePages("app")

# the app's pages, and a page for each primitive (see primitive_pages)
var site = router()
site.pages.add primitive_pages.pages()

when defined(js):
  start(site)
else:
  writeSpa(site, "build/docs", appLayout.themes, title = "Stack")
