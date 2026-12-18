## The docs site. Natively it writes the pages to build/docs, and with -d:apple the Apple app to build/apple;
## compiled with nim js it is the pages' app.js. Natively, `pictures` takes the pictures of the examples on a
## platform's devices instead (see .github/workflows).
##   nim r docs/src/main.nim
##   nim js -d:release -o:build/docs/app.js docs/src/main.nim
##   nim r docs/src/main.nim pictures <platform> <folder> [--<option>:<value> ...]
import router, ui, platform_web, platform_apple
import routes, examples

const pictureBranch {.strdefine.} = "https://raw.githubusercontent.com/k2on/stack/pictures/"
  ## Where the Apple devices' pictures are: a branch of their own, one commit, replaced by each run of the Apple
  ## workflow, which takes them once the site is up. -d:pictureBranch=<URL> takes them from elsewhere, as a preview
  ## of pictures not yet pushed.

# The platforms the docs show, in the Code picker's order, each with where its pictures are: the web's on the
# site, taken by the Docs workflow as it builds it; Apple's on the pictures branch.
docs([(web, "shots/"), (apple, pictureBranch)], drawnOn = when defined(appleCore): apple else: web)

routePages("app")

when defined(js):
  import router_platform_web
  start(router())
elif defined(appleCore):
  import router_platform_apple
  exportApp(router())  # the Apple app's core (see writeApp)
else:
  import std/[os, parseopt, strutils, tables]
  import router_platform_web
  when defined(apple): import router_platform_apple
  import platform/pictures

  proc shots(): seq[Shot] =
    ## The docs' pages, as the router's facts: the app as it starts, at /, its sidebar shown (screen); and each
    ## example's box, the view identified example-<id>, 2:1, on its page, its detail alone (a sidebar beside it, on
    ## a wide screen, can throw a shadow over the box's edge), or, for a windowed one, the whole window of its own
    ## page, its split view's sidebar shown, a phone's tall screen cropped to a band on what is drawn.
    result.add Shot(name: "screen", facts: @[("router/location", "/"), ("router/sidebarVisibility", "all")])
    for p in primitives:
      for e in p.examples:
        result.add:
          if windowed(p.name):
            Shot(name: e.id, fit: band, facts: @[("router/location", "/window-" & e.id),
                 ("router/compactColumn", "sidebar"), ("router/sidebarVisibility", "all")])
          else:
            Shot(name: e.id, identifier: "example-" & e.id, fit: middle, facts: @[("router/location", "/" & p.name),
                 ("router/compactColumn", "detail"), ("router/sidebarVisibility", "detailOnly")])

  if paramCount() > 0 and paramStr(1) == "pictures":
    # pictures <platform> <folder> [--<option>:<value> ...]: on each of its devices, into <folder>/<device>, built
    # and started by its driver, with the options its package names; the first device's fact server on
    # STACK_PICTURES_PORT (8775), the next's on the next
    var words: seq[string]
    var options: Table[string, string]
    for kind, key, value in getopt(commandLineParams()[1 .. ^1]):
      if kind == cmdArgument: words.add key else: options[key] = value
    if words.len != 2: quit "usage: pictures <platform> <folder> [--<option>:<value> ...]"
    var missing = -1
    for p in platforms:
      if p.id == words[0]:
        missing = takePictures(p, p.driver(options), shots(), words[1], parseInt(getEnv("STACK_PICTURES_PORT", "8775")),
                               appearances = if p.id == web.id: @["light"] else: @["light", "dark"])  # the site isn't dark yet
    if missing < 0: quit "no platform " & words[0]
    if missing > 0: quit $missing & " pictures not taken"
  else:
    writeSpa(router(), "build/docs", appLayout.themes, title = "Stack")
    when defined(apple):
      const docsSite {.strdefine.} = "https://k2on.github.io/stack/"
        ## The site, whose pictures of the web the app shows: -d:docsSite=<URL> for another, as a preview
      writeApp(router(), "build/apple", appLayout.themes, title = "Stack", site = docsSite)
