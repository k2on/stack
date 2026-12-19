## How a tool works a running app, on any platform: over HTTP, on localhost, to the app's fact server (in the
## Apple app ui_platform_apple's fact_server.swift, and in the Android app ui_platform_android's fact_server.kt, in
## debug builds; on the web platform_web's browser.mjs, which drives a headless browser showing the site).
##
##   POST /                        facts, {"a": attribute, "v": value} or a list of them, applied as one message to
##                                 the app (entity 0, or "e"); its answer is the path shown. GET, the path alone.
##   POST /screenshot/<identifier> after the facts, if any, a screenshot, as PNG, of the view with the
##        ?scale=2                 accessibility identifier, once it has settled: its images loaded, no animation
##                                 running. Its pixels to a point are in X-Scale, which may not be the scale asked
##                                 for (a Mac draws at its screen's). /screenshot is of the whole window or screen.
##        &pointer=/path           and the pointer over the link to the path, drawn (the web's and a Mac's)
##        &scroll=120              and the page scrolled down that many points, as a reader would: its widest
##                                 scroll view's (the page's, or a phone's list)
##   GET /appearance/<name>        the app drawn dark, light or as the system is (system)
##
## An app can also be started with facts, applied before it draws anything (a driver's launch): in the Apple app
## from STACK_FACTS, the same JSON, and in the Android app from its intent's STACK_FACTS.
##
## Here a tool's side of it.
import std/[httpclient, json, os, strutils, times, uri]
import ../platform
export Fact

proc json*(facts: openArray[Fact]): string =
  ## The facts as the protocol's JSON: a list of {"a": attribute, "v": value}.
  var list = newJArray()
  for f in facts: list.add %*{"a": f.a, "v": f.v}
  $list

type
  App* = object
    ## A running app, by its fact server's address.
    url*: string
  Image* = tuple[png: string, scale: int]
    ## A screenshot, as PNG, and its pixels to a point

proc app*(port: int): App = App(url: "http://localhost:" & $port)

proc body(facts: openArray[Fact]): string = json(facts)

proc request(app: App, path: string, facts: openArray[Fact] = []): Response =
  let client = newHttpClient(timeout = 30_000)
  try:
    result = if facts.len == 0: client.request(app.url & path, HttpGet)
             else: client.request(app.url & path, HttpPost, body(facts))
    discard result.body  # read before the client closes
  finally: client.close()

proc waitFor*(app: App, seconds = 120) =
  ## Until the app answers, or fails after the seconds.
  let start = epochTime()
  while true:
    try:
      discard app.request("/")
      return
    except CatchableError:
      if epochTime() - start > float(seconds): raise newException(IOError, "no app at " & app.url)
      sleep 200

proc send*(app: App, facts: openArray[Fact]): string =
  ## Sends the facts; the path shown after them.
  let r = app.request("/", facts)
  if not r.code.is2xx: raise newException(IOError, r.body)
  r.body.strip

proc appearance*(app: App, name: string) =
  ## The app drawn dark, light or as the system is.
  let r = app.request("/appearance/" & name)
  if not r.code.is2xx: raise newException(IOError, r.body)

proc screenshot*(app: App, identifier = "", facts: openArray[Fact] = [], scale = 2, pointer = "",
                 scroll = 0): Image =
  ## A screenshot of the view with the identifier, or the whole window, after the facts, with the pointer over
  ## the link to the path pointer names, if any, where a pointer hovers, and the page scrolled down by scroll
  ## points; an empty png if there is no such view.
  let r = app.request("/screenshot" & (if identifier == "": "" else: "/" & identifier) & "?scale=" & $scale &
                      (if pointer == "": "" else: "&pointer=" & encodeUrl(pointer)) &
                      (if scroll == 0: "" else: "&scroll=" & $scroll), facts)
  if not r.code.is2xx: return ("", 0)
  (r.body, (if r.headers.hasKey("X-Scale"): parseInt(r.headers["X-Scale"]) else: scale))
