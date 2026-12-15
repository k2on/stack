## The docs site. Natively it writes the pages to build/docs, and with -d:apple the Apple app to build/apple;
## compiled with nim js it is the pages' app.js.
##   nim r docs/src/main.nim
##   nim js -d:release -o:build/docs/app.js docs/src/main.nim
import router, router_platform_web, router_platform_apple, ui
import routes

routePages("app")

when defined(js):
  start(router())
elif defined(appleCore):
  exportApp(router())  # the Apple app's core (see writeApp)
else:
  writeSpa(router(), "build/docs", appLayout.themes, title = "Stack")
  when defined(apple): writeApp(router(), "build/apple", appLayout.themes, title = "Stack")
