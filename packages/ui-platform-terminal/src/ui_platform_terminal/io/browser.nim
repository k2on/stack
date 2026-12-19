## A terminal in a web page: xterm.js, which the page makes (platform_terminal's page) as window.stackTerm, sized to
## the window. The app writes it the same bytes as a real terminal, and reads what it sends: keys, and the mouse
## in SGR's encoding, as a real one. Its colors are 24-bit; its color scheme the browser's (prefers-color-scheme),
## which the page gives xterm.js too. Facts from a tool come as the stack:facts event, as on the web (see
## platform/protocol), and a tool finds a view or a link on it by window.stackFind (see Handlers.find).
import ../[ansi, io]

proc termWrite(s: cstring) {.importjs: "window.stackTerm.write(#)".}
proc termCols(): int {.importjs: "(window.stackTerm.cols@)".}
proc termRows(): int {.importjs: "(window.stackTerm.rows@)".}
proc onData(f: proc (s: cstring)) {.importjs: "window.stackTerm.onData(#)".}
proc onResize(f: proc ()) {.importjs: "window.stackTerm.onResize(#)".}
proc onFacts(f: proc (json: cstring)) {.importjs: "addEventListener('stack:facts', e => (#)(String(e.detail)))".}
proc darkNow(): bool {.importjs: "(matchMedia('(prefers-color-scheme: dark)').matches@)".}
proc onScheme(f: proc ()) {.importjs: "matchMedia('(prefers-color-scheme: dark)').addEventListener('change', #)".}
proc clipboard(text: cstring) {.importjs: "navigator.clipboard?.writeText(#)".}
proc setFind(f: proc (name: cstring, link: bool): seq[int]) {.importjs: "window.stackCellsOf = #".}

proc browserIo*(): Io =
  let io = Io(depth: trueColor)
  io.size = proc (): tuple[cols, rows: int] = (termCols(), termRows())
  io.write = proc (s: string) = termWrite(cstring(s))
  io.copy = proc (text: string) = clipboard(cstring(text))
  io.stop = proc () = discard  # a page goes on
  io.run = proc (h: Handlers) =
    io.write enter
    onData(proc (s: cstring) = h.bytes($s))
    onResize(proc () = h.resize())
    onFacts(proc (json: cstring) = h.facts($json))
    onScheme(proc () = h.scheme(darkNow()))
    if h.find != nil:
      setFind(proc (name: cstring, link: bool): seq[int] =
        let r = h.find($name, link)
        @[r.x, r.y, r.w, r.h])
    h.scheme(darkNow())
    h.resize()
  io
