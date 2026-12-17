## The docs site. Natively it writes the pages to build/docs, and with -d:apple the Apple app to build/apple;
## compiled with nim js it is the pages' app.js.
##   nim r docs/src/main.nim
##   nim js -d:release -o:build/docs/app.js docs/src/main.nim
import router, ui
import routes, examples

routePages("app")

when defined(js):
  import router_platform_web
  start(router())
elif defined(appleCore):
  import router_platform_apple
  exportApp(router())  # the Apple app's core (see writeApp)
else:
  import std/os
  import router_platform_web
  writeSpa(router(), "build/docs", appLayout.themes, title = "Stack")
  # the pictures of the examples CI took, for the pages; and the examples, a line each, its page and its id, for CI
  # to take their pictures (see .github/workflows/apple.yml)
  if dirExists("build/shots"): copyDir("build/shots", "build/docs/shots")
  var list = ""
  for p in primitives:
    for e in p.examples: list.add "/" & p.name & " " & e.id & "\n"
  writeFile("build/examples.txt", list)
  when defined(apple):
    import router_platform_apple
    writeApp(router(), "build/apple", appLayout.themes, title = "Stack", site = "https://k2on.github.io/stack/")
    writeFile("build/apple/examples.txt", list)
