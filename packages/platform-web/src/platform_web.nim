## The web's platform: views as HTML, drawn by router_platform_web's rules (ui's primitives and the router's), in a
## browser. As part of an app (see app): web(site, kind), which in JavaScript runs its pages, and natively is the
## command `build web`, its pages, as a single-page app's (spa: they load app.js, the app's main, which it compiles
## with nim js) or plain pages (pages, with plain links). Its driver, for tools, is platform_web/driver; an app (JavaScript, or an
## Apple app's core) has none.
import ui, ui_platform_web, router_platform_web
import platform, app
export platform
when not defined(js) and not defined(appleCore):
  import std/[os, osproc]
  import platform_web/driver

  proc compileApp*(main, dir: string) =
    ## The app's main compiled with nim js, the Nim compiler this was built with, as dir/app.js.
    let command = quoteShellCommand([getCurrentCompilerExe(), "js", "--hints:off", "-d:release",
                                     "-o:" & dir / "app.js", main])
    if execCmd(command) != 0: quit "failed: " & command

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
  # its driver serves this app's pages; in JavaScript, the app is the web's, unless it is the terminal's in a page
  a.register(webPlatform.withOptions({"site": w.dir}), defined(js) and not defined(terminalApp))
  a.site = w.site
  when defined(js):
    when not defined(terminalApp):
      a.starts.add proc () = start(a.router)
  elif not defined(appleCore):
    a.command("build web", "", "its pages, into " & w.dir & (if w.kind == spa: ", with app.js" else: ""),
      proc (args: seq[string]) =
        if w.kind == spa:
          writeSpa(a.router, w.dir, a.themes, title = a.name)
          compileApp(a.main, w.dir)
        else: write(a.router, w.dir, a.themes, title = a.name))
