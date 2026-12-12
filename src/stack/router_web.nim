## The router on the web. Natively, it writes each route as an HTML file. Compiled to JavaScript (nim js), `start`
## turns those pages into a single-page app: links and back/forward render the route in place, and every
## navigation goes through the shared fact log, which devtools can read.
import std/[options, strutils]
import ui, ui_web, router

proc file*(path: string): string =
  let p = path.strip(trailing = false, chars = {'/'})
  (if p == "": "index" else: p) & ".html"

proc up(source: string): string = "../".repeat(file(source).count('/'))

proc links(source: string): Rule =
  result = proc (view: View, render: Render): Option[string] =
    if view.kind != "link": return none(string)
    some("<a href=\"" & up(source) & file(view.prop("to")) & "\">" & render(view.children[0]) & "</a>")

proc html*(page: Page): string = render([links(page.path), Rule(primitives)], page.view)

when not defined(js):
  import std/os

  proc writeWith(router: Router, dir: string, wrap: proc (page: Page, body: string): string) =
    for page in router.pages:
      let path = dir / file(page.path)
      createDir(parentDir(path))
      writeFile(path, wrap(page, html(page)))

  proc write*(router: Router, dir: string) =
    ## Static pages, with plain links between them.
    writeWith(router, dir, proc (page: Page, body: string): string = "<!DOCTYPE html>" & body)

  proc writeSpa*(router: Router, dir: string) =
    ## Pages that load app.js, the app compiled with nim js, which calls start.
    writeWith(router, dir, proc (page: Page, body: string): string =
      "<!DOCTYPE html><main>" & body & "</main><script src=\"" & up(page.path) & "app.js\"></script>")

else:
  import data

  type
    Event {.importc.} = ref object of RootObj
    Element {.importc.} = ref object of RootObj

  proc addEventListener(target: JsRoot, kind: cstring, f: proc (e: Event)) {.importjs: "#.addEventListener(@)".}
  proc windowObject(): JsRoot {.importjs: "(window@)".}
  proc documentObject(): JsRoot {.importjs: "(document@)".}
  proc pathname(): cstring {.importjs: "(location.pathname@)".}
  proc origin(): cstring {.importjs: "(location.origin@)".}
  proc pushState(url: cstring) {.importjs: "history.pushState(null, '', #)".}
  proc scrollTop() {.importjs: "window.scrollTo(0, 0@)".}
  proc setMain(html: cstring) {.importjs: "document.querySelector('main').innerHTML = #".}
  proc randomId(): float {.importjs: "Math.floor(Math.random() * 9007199254740992@)".}
  proc defaultPrevented(e: Event): bool {.importjs: "#.defaultPrevented".}
  proc plainLeftClick(e: Event): bool {.importjs: "(e => e.button === 0 && !(e.metaKey || e.ctrlKey || e.shiftKey || e.altKey))(#)".}
  proc preventDefault(e: Event) {.importjs: "#.preventDefault()".}
  proc anchor(e: Event): Element {.importjs: "(e => e.target instanceof Element ? e.target.closest('a') : null)(#)".}
  proc isNil(a: Element): bool {.importjs: "(# == null)".}
  proc target(a: Element): cstring {.importjs: "#.target".}
  proc origin(a: Element): cstring {.importjs: "#.origin".}
  proc pathname(a: Element): cstring {.importjs: "#.pathname".}
  proc href(a: Element): cstring {.importjs: "#.href".}
  proc detail(e: Event): cstring {.importjs: "String(#.detail)".}
  proc dispatch(kind, detail: cstring) {.importjs: "window.dispatchEvent(new CustomEvent(#, { detail: # }))".}

  var source: Source

  proc send(m: Message) =
    ## Hands a message to whoever listens on the page, e.g. the devtools extension.
    dispatch("stack:out", cstring(encode(m)))

  proc update(f: proc (db: Db): Db): Db =
    ## Updates the shared log and sends the change.
    let (next, m) = source.update(f)
    source = next
    send(m)
    next.db

  proc routePath(router: Router, path: string): Option[string] =
    let last = path[path.rfind('/') + 1 .. ^1]
    let name = if last == "": "index.html" else: last
    for page in router.pages:
      if file(page.path) == name: return some(page.path)

  proc go(router: Router, path: string) =
    let db = update(proc (db: Db): Db = navigate(db, path))
    let now = current(db)
    for page in router.pages:
      if page.path == now:
        setMain(cstring(html(page)))
        scrollTop()
        return

  proc start*(router: Router) =
    source = Source(id: uint64(randomId()))
    let first = routePath(router, $pathname())
    if first.isSome: discard update(proc (db: Db): Db = navigate(db, first.get))

    windowObject().addEventListener("stack:in", proc (e: Event) =
      let m = decode($e.detail)
      if m.isSome:
        let reply = source.answer(m.get)
        if reply.isSome: send(reply.get))

    documentObject().addEventListener("click", proc (e: Event) =
      if e.defaultPrevented or not e.plainLeftClick: return
      let a = e.anchor
      if a.isNil or a.target != "" or a.origin != origin(): return
      let path = routePath(router, $a.pathname)
      if path.isSome:
        e.preventDefault()
        pushState(a.href)
        go(router, path.get))

    windowObject().addEventListener("popstate", proc (e: Event) =
      let path = routePath(router, $pathname())
      if path.isSome: go(router, path.get))
