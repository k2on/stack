## The single-page app, for the JS backend: included by router_platform_web, whose file and html it uses.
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
var listeners: seq[proc (db: Db)]

proc send(m: Message) =
  ## Hands a message to whoever listens on the page, e.g. the devtools extension.
  dispatch("stack:out", cstring(encode(m)))

proc onUpdate*(f: proc (db: Db)) =
  ## Calls f with the data after every update, e.g. to show the state the app keeps there.
  listeners.add f

proc update*(f: proc (db: Db): Db): Db =
  ## Updates the app's data, sends the change, and tells the onUpdate listeners.
  let (next, m) = source.update(f)
  source = next
  send(m)
  for l in listeners: l(next.db)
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
