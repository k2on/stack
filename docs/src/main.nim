## The docs site. Natively it writes the pages to build/docs; compiled with nim js it is their app.js.
##   nim r docs/src/main.nim
##   nim js -d:release -o:build/docs/app.js docs/src/main.nim
import router, router_platform_web, ui
import routes

routePages("app")

when defined(js):
  import data, ui_platform_web
  # Show the theme the data names; for now, switch from the console: selectTheme("terminal").
  onUpdate(proc (db: Db) = showTheme(indexPage.selectedTheme(db)))
  proc select(name: cstring) = discard update(proc (db: Db): Db = indexPage.selectTheme(db, $name))
  {.emit: "globalThis.selectTheme = `select`;".}
  start(router())
else:
  writeSpa(router(), "build/docs", indexPage.themes)
