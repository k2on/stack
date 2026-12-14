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
proc detail(e: Event): cstring {.importjs: "String(#.detail)".}
proc emit(kind, detail: cstring) {.importjs: "window.dispatchEvent(new CustomEvent(#, { detail: # }))".}

proc selection(e: Event): cstring {.importjs: "(e => e.target instanceof HTMLSelectElement ? " &
  "e.target.dataset.selection ?? null : null)(#)".}
proc chosen(e: Event): cstring {.importjs: "#.target.value".}

var source: Source
var listeners: seq[proc (db: Db)]

proc send(m: Message) =
  ## Hands a message to whoever listens on the page, e.g. the devtools extension.
  emit("stack:out", cstring(encode(m)))

proc subscribe*(view: proc (db: Db)) =
  ## Calls view with the data after every message, to show what it says. The router's pages are one.
  listeners.add view

proc dispatch*(m: Msg) =
  ## The Elm loop: the update applies the message to the data, the change goes to peers (e.g. the devtools),
  ## and every subscriber shows the new data.
  let (next, patch) = source.update(proc (db: Db): Db = db.update(m))
  source = next
  send(patch)
  for view in listeners: view(next.db)

proc routePath(router: Router, path: string): Option[string] =
  let last = path[path.rfind('/') + 1 .. ^1]
  let name = if last == "": "index.html" else: last
  for page in router.pages:
    if file(page.path) == name: return some(page.path)

proc pages(router: Router, base, shown: string): proc (db: Db) =
  ## The router's view: the page at the path the data names, drawn from the data after every message, so all it
  ## shows comes from there, the address bar too (base is the site's folder in it). A new page starts at the top.
  var shown = shown
  result = proc (db: Db) =
    let now = current(db)
    for page in router.pages:
      if page.path == now:
        setMain(cstring(html(router, page, db)))
        if now != shown:
          if routePath(router, $pathname()) != some(now): pushState(cstring(base & file(now)))
          scrollTop()
        shown = now
        return

proc start*(router: Router) =
  ## Runs the app: the page in the address bar, served as written, is already shown.
  source = Source(id: uint64(randomId()))
  let first = routePath(router, $pathname())
  # the site's folder: the address without the first page's file
  var base = $pathname()
  if first.isSome and base.endsWith(file(first.get)): base.setLen(base.len - file(first.get).len)
  subscribe(pages(router, base, first.get("")))
  if first.isSome: dispatch(navigate(first.get))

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
      dispatch(navigate(path.get)))

  documentObject().addEventListener("change", proc (e: Event) =
    # a picker sets what it chooses to the option chosen
    let name = e.selection
    if not name.isNil: dispatch(attribute[string]($name).msg($e.chosen)))

  windowObject().addEventListener("popstate", proc (e: Event) =
    let path = routePath(router, $pathname())
    if path.isSome: dispatch(navigate(path.get)))
