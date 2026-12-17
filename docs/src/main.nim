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
  import router_platform_web
  writeSpa(router(), "build/docs", appLayout.themes, title = "Stack")
  # the examples, a line each, its page and its id, for CI to take their pictures (see .github/workflows): a
  # windowed one's page is its window's, and the line ends with "window", for a picture of the whole window
  var list = ""
  for p in primitives:
    for e in p.examples:
      list.add(if windowed(p.name): "/window-" & e.id & " " & e.id & " window\n" else: "/" & p.name & " " & e.id & "\n")
  writeFile("build/examples.txt", list)
  when defined(apple):
    import router_platform_apple
    const docsSite {.strdefine.} = "https://k2on.github.io/stack/"
      ## The site, whose pictures of the web the app shows: -d:docsSite=<URL> for another, as a preview
    writeApp(router(), "build/apple", appLayout.themes, title = "Stack", site = docsSite)
    writeFile("build/apple/examples.txt", list)
