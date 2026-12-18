## Screenshots of any app made with the router, on every device of its platforms, in light and dark: each view its
## pages mark with ui's .screenshot(), as they start, found by drawing every page as data, and taken through each
## platform's driver (see screenshot/take). For a tool, not an app: from an app's main, natively,
##   if not screenshot(router(), [web, apple]): <write the app as usual>
## so that `<app> screenshot <platform> <folder> [--<option>:<value> ...]` takes them, into <folder>/<device>, the
## app built and started by the platform's driver with the options its package names. The first device's fact
## server is on STACK_SCREENSHOT_PORT (8775), the next's on the next.
##
## A view's screenshot is taken with its page's detail alone (a split view's sidebar beside it, on a wide screen,
## can throw a shadow over it, and on a phone the detail is pushed over the list); a window's with its split view's
## sidebar shown.
import std/[os, parseopt, strutils, tables]
import data, ui, router, platform
import screenshot/take
export take

proc named(path: string): string =
  ## A page's window's screenshot's name: its path's, index for /.
  if path == "/": "index" else: path[1 .. ^1].replace('/', '-')

proc marks(view: View, names: var seq[string], window: var bool) =
  ## The view's screenshot marks and those of everything in it: the views' names, and whether one is the window's.
  for m in view.modifiers:
    if m.name == "screenshot":
      if m.prop("name") == "": window = true else: names.add m.prop("name")
    for child in m.children: marks(child, names, window)
  for child in view.children: marks(child, names, window)

proc screenshots*(router: Router): seq[Screenshot] =
  ## Every marked view in the app's pages, as each page starts, and the window of each page marked as a whole.
  for page in router.pages:
    var names: seq[string]
    var window = false
    marks(router.show(page, Db()), names, window)
    if window:
      result.add Screenshot(name: named(page.path), facts: @[(toProp(location), page.path),
                            (toProp(compactColumn), "sidebar"), (toProp(sidebarVisibility), "all")])
    for name in names:
      result.add Screenshot(name: name, identifier: name, facts: @[(toProp(location), page.path),
                            (toProp(compactColumn), "detail"), (toProp(sidebarVisibility), "detailOnly")])

proc screenshot*(router: Router, platforms: openArray[Platform], appearances = @["light", "dark"]): bool =
  ## If the command line is `screenshot <platform> <folder> [--<option>:<value> ...]`: the app's screenshots on
  ## each of the platform's devices, and true; it quits if no platform has the id or a screenshot wasn't taken.
  ## false for any other command line, for the app to go on.
  if paramCount() == 0 or paramStr(1) != "screenshot": return false
  var words: seq[string]
  var options: Table[string, string]
  for kind, key, value in getopt(commandLineParams()[1 .. ^1]):
    if kind == cmdArgument: words.add key else: options[key] = value
  if words.len != 2: quit "usage: screenshot <platform> <folder> [--<option>:<value> ...]"
  for p in platforms:
    if p.id == words[0]:
      let missing = take(p, p.driver(options), screenshots(router), words[1],
                         parseInt(getEnv("STACK_SCREENSHOT_PORT", "8775")), appearances)
      if missing > 0: quit $missing & " screenshots not taken"
      return true
  quit "no platform " & words[0]
