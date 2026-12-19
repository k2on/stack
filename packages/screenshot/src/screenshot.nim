## Screenshots of an app, on every device of its platforms, in light and dark: each view its pages mark with ui's
## .screenshot(), as they start, found by drawing every page as data, and taken through each platform's driver
## (see screenshot/take). As part of an app (see app), screenshots(), natively the command
##   screenshot <platform> <folder> [--<option>:<value> ...]
## which takes them into <folder>/<device>, the app built and started by the platform's driver with the options its
## package names; --devices:<id>,<id> takes only those devices'. The app's first run's fact server is on STACK_SCREENSHOT_PORT (8775), each next run's on the next
## port (see screenshot/take).
##
## A view's screenshot is taken with its page's detail alone (a split view's sidebar beside it, on a wide screen,
## can throw a shadow over it, and on a phone the detail is pushed over the list); a window's with its split view's
## sidebar shown.
import data, ui, router, platform, app
when not defined(js) and not defined(appleCore) and not defined(androidCore):
  import std/[os, parseopt, sequtils, strutils, tables]
  import screenshot/take
  export take

  proc named(path: string): string =
    ## A page's window's screenshot's name: its path's, index for /.
    if path == "/": "index" else: path[1 .. ^1].replace('/', '-')

  proc collect(view: View, names: var seq[string], whole: var bool, at, pointer: var string) =
    ## The view's screenshot marks and those of everything in it: the views' names, and whether one is the window's,
    ## the path the app is at for it, and the link the pointer is over.
    for m in view.modifiers:
      if m.name == "screenshot":
        if m.prop("name") == "": (whole, at, pointer) = (true, m.prop("path"), m.prop("pointer"))
        else: names.add m.prop("name")
      for child in m.children: collect(child, names, whole, at, pointer)
    for child in view.children: collect(child, names, whole, at, pointer)

  proc marked*(router: Router): seq[Screenshot] =
    ## Every marked view in the app's pages, as each page starts, and the window of each page marked as a whole.
    for page in router.pages:
      var names: seq[string]
      var whole = false  # the window's
      var at, pointer = ""
      collect(router.show(page, Db()), names, whole, at, pointer)
      if whole:
        # at another path, the page drawn all the same (router/window)
        let path = if at == "": @[(toProp(location), page.path)]
                   else: @[(toProp(location), at), (toProp(window), page.path)]
        result.add Screenshot(name: named(page.path), pointer: pointer, facts: path &
                              @[(toProp(compactColumn), "sidebar"), (toProp(sidebarVisibility), "all")])
      for name in names:
        result.add Screenshot(name: name, identifier: name, facts: @[(toProp(location), page.path),
                              (toProp(compactColumn), "detail"), (toProp(sidebarVisibility), "detailOnly")])

  proc screenshot*(router: Router, platforms: openArray[Platform], args: seq[string],
                   appearances = @["light", "dark"]) =
    ## `<platform> <folder> [--<option>:<value> ...]`: the app's screenshots on each of the platform's devices; it
    ## quits if no platform has the id or a screenshot wasn't taken.
    var words: seq[string]
    var options: Table[string, string]
    for kind, key, value in getopt(args):
      if kind == cmdArgument: words.add key else: options[key] = value
    if words.len != 2: quit "usage: screenshot <platform> <folder> [--<option>:<value> ...]"
    for p in platforms:
      if p.id == words[0]:
        let devices = options.getOrDefault("devices").split(',').filterIt(it != "")
        let missing = take(p, p.driver(options), marked(router), words[1],
                           parseInt(getEnv("STACK_SCREENSHOT_PORT", "8775")), appearances, devices = devices)
        if missing > 0: quit $missing & " screenshots not taken"
        return
    quit "no platform " & words[0]

type Screenshots* = object
  appearances*: seq[string]  ## light and dark, by default

proc screenshots*(appearances = @["light", "dark"]): Screenshots = Screenshots(appearances: appearances)

template use*(a: App, s: Screenshots) =
  when not defined(js) and not defined(appleCore) and not defined(androidCore):
    a.command("screenshot", "<platform> <folder> [--<option>:<value> ...]", "the screenshots its pages mark",
      proc (args: seq[string]) = screenshot(a.router, platforms(), args, s.appearances))
