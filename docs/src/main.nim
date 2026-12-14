## The docs site. Natively it writes the pages to build/docs; compiled with nim js it is their app.js.
##   nim r docs/src/main.nim
##   nim js -d:release -o:build/docs/app.js docs/src/main.nim
import router, router_platform_web, ui
import routes

routePages("app")

when defined(js):
  start(router(indexPage.layout))
else:
  writeSpa(router(indexPage.layout), "build/docs", indexPage.themes, title = "Stack")
