## The web's platform: views as HTML, drawn by router_platform_web's rules (ui's primitives and the router's), in a
## browser. As part of an app (see app): web(site, kind), which in JavaScript runs its pages, and natively is the
## command `build web`, its pages (a build, see app's build), as a single-page app's (spa: they load app.js, the
## app's main, which it compiles with nim js) or plain pages (pages, with plain links). Its driver, for tools, is
## platform_web/driver; an app (JavaScript, or an Apple app's core) has none.
import ui, ui_platform_web, router_platform_web
import platform, app
export platform
when stackApp == "":
  import std/os
  import build
  import platform_web/driver

  proc appJs*(main, dir: string): Output =
    ## The app's main compiled with nim js, the Nim compiler this was built with, as dir/app.js.
    let command = nimCommand("js", main, ["-d:release", "-d:stackApp=web"], dir / "app.js")
    made(dir / "app.js", quoteShellCommand(command), proc (path: string) = run(command))

const browser* = Device(id: "browser", name: "Browser", size: (1000, 500), compact: false, inputs: {cursor, keyboard})
  ## a desktop browser's window, 2:1 as the docs' screenshots are
const phone* = Device(id: "phone", name: "Phone", size: (393, 852), compact: true, inputs: {touch})
  ## a phone's browser, an iPhone's screen

let webPlatform* = Platform(id: "web", name: "Web", language: "html", languageName: "HTML", systemImage: "globe", devices: @[browser, phone],
  code: proc (view: View, shape: Shape): string = pretty(html(view, "/")),
  driver: when declared(webDriver): webDriver else: nil)

type
  WebKind* = enum
    spa    ## pages that load app.js, which runs them as the data changes
    pages  ## plain pages, with plain links between them, and switches that work without JavaScript
  Web* = object
    site*: string     ## the site's URL, where it is served
    kind*: WebKind
    dir*: string      ## where `build web` writes it

proc web*(site = "", kind = spa, dir = "build/web"): Web = Web(site: site, kind: kind, dir: dir)

template use*(a: App, w: Web) =
  a.register(webPlatform.withOptions({"site": w.dir}))  # its driver serves this app's pages
  a.site = w.site
  when stackApp == "web":
    a.starts.add proc () = start(a.router)
  elif stackApp == "":
    a.build("web", "", "its pages, into " & w.dir & (if w.kind == spa: ", with app.js" else: ""),
      proc (args: seq[string]): Build =
        case w.kind
        of spa: router_platform_web.spa(a.router, a.themes, a.name, w.dir) & build([appJs(a.main, w.dir)])
        of pages: router_platform_web.pages(a.router, a.themes, a.name, w.dir))
