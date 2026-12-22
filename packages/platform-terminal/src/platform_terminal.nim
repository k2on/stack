## The terminal's platform: views drawn in a terminal's cells, by router_platform_terminal's rules (ui's primitives
## and the router's). As part of an app (see app): terminal(dir, web), which compiled as the terminal's app
## (-d:stackApp=terminal) runs it, and natively is the command `build terminal`: the app for a terminal, a program of its
## own, and the same in a web page, xterm.js running its app.js. Its devices are the page's, in a browser, which a
## tool's driver (platform_terminal/driver, the web's) takes screenshots in; an app has no driver.
import data, ui, router_platform_terminal, ui_platform_terminal
import platform, app
export platform
when stackApp == "":
  import std/[os, strutils]
  import build
  import platform_terminal/[driver, page]

  proc terminalBuild*(main, name, dir, web: string, args: seq[string]): build.Build =
    ## The app compiled for a terminal, the Nim compiler this was built with compiling it: natively, as
    ## dir/<name>, and to JavaScript, as web/app.js, with the page and xterm.js beside it. `native` or `web`
    ## builds that one alone.
    let which = if args.len > 0: args[0] else: "all"
    if which notin ["all", "native", "web"]: quit "usage: build terminal [native|web]"
    var program = ""
    for c in name:
      if c in {'a'..'z', 'A'..'Z', '0'..'9', '-', '_'}: program.add c.toLowerAscii
    if program == "": program = "app"
    proc compiled(backend, output: string): Output =
      let command = nimCommand(backend, main, ["-d:release", "-d:stackApp=terminal"], output)
      made(output, quoteShellCommand(command), proc (path: string) = run(command))
    if which in ["all", "native"]:
      result.outputs.add compiled("c", dir / program)
    if which in ["all", "web"]:
      result.outputs.add [compiled("js", web / "app.js"), text(web / "index.html", page(name)),
                          text(web / "xterm.js", xtermJs), text(web / "xterm.css", xtermCss),
                          text(web / "xterm.LICENSE", xtermLicense)]

const
  terminalWindow* = Device(id: "terminal", name: "Terminal", size: (1000, 500), compact: false,
                           inputs: {cursor, keyboard})
    ## a terminal's window in a browser, about 118 by 29 cells, 2:1 as the docs' screenshots are
  narrowTerminal* = Device(id: "terminal-narrow", name: "Narrow terminal", size: (400, 640), compact: true,
                           inputs: {cursor, keyboard})
    ## one under 80 columns, about 47 by 37, where a split view shows a column at a time

let terminalPlatform* = Platform(id: "terminal", name: "Terminal", language: "text", languageName: "Text",
  systemImage: "terminal", devices: @[terminalWindow, narrowTerminal],
  code: proc (view: View, shape: Shape): string = textOf(router_platform_terminal.rules(Db()), view, 64),
  driver: when declared(terminalDriver): terminalDriver else: nil)
  ## Its code is what it draws: the view as text, as a terminal 64 columns wide shows it.

type Terminal* = object
  dir*: string  ## where `build terminal` writes the program
  web*: string  ## and the page

proc terminal*(dir = "build/terminal", web = ""): Terminal =
  Terminal(dir: dir, web: if web == "": dir & "/web" else: web)

template use*(a: App, t: Terminal) =
  # its driver shows this app's page
  a.register(terminalPlatform.withOptions({"site": t.web}))
  when stackApp == "terminal":
    a.starts.add proc () = start(a.router)
  elif stackApp == "":
    a.build("terminal", "[native|web]", "the app for a terminal, into " & t.dir & ", and in a page, into " & t.web,
            proc (args: seq[string]): build.Build = terminalBuild(a.main, a.name, t.dir, t.web, args))
