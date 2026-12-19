## The single-page app, for the JS backend: included by router_platform_web, whose file and html it uses.
import std/json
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
proc shownScreen(path: cstring, pushed: bool) {.importjs: "stackShown(@)".}
{.emit: """
/* Where each screen was scrolled, as a phone's navigation stack keeps it: the list (a split view's sidebar on a
   phone) one screen, each page another. What scrolls is the window (a phone's) and a split view's page (its own
   column on a wider screen). A page newly opened starts at the top; the list, and a page gone back to, where it
   was. The browser's own restoring is off: it would give the window's one place to whichever screen is shown. */
history.scrollRestoration = 'manual';
const stackScrolls = {};
let stackKey = null;
function stackScrollers() {
  return [document.scrollingElement, ...document.querySelectorAll('.splitView > .detail')];
}
addEventListener('scroll', () => {
  if (stackKey) stackScrolls[stackKey] = stackScrollers().map(e => e.scrollTop);
}, { capture: true, passive: true });
function stackShown(path, pushed) {
  const list = document.querySelector('.splitView > .detail > .back :checked') != null;
  const key = list ? 'list' : 'page ' + path;
  if (key === stackKey) return;
  const left = stackKey;
  stackKey = key;
  const saved = pushed && !list ? undefined : stackScrolls[key];
  stackScrollers().forEach((e, i) => { e.scrollTop = saved?.[i] ?? 0; });
  // on a phone the screen left, under or sliding off, is a screen tall (see split_view), scrolled where it was in
  // the window, as a phone's stays as the next slides over it
  const back = document.querySelector('.splitView > .detail > .back');
  if (left && back && getComputedStyle(back).display !== 'none') {
    const hidden = document.querySelector(list ? '.splitView > .detail' : '.splitView > .sidebarColumn');
    if (hidden) hidden.scrollTop = stackScrolls[left]?.[0] ?? 0;
  }
}
""".}
{.emit: """
/* Updates a live node to match a new one, changing only what differs, so what's on the page stays (focus, a
   transition under way, a checkbox the reader just switched). The children are paired without the text that is only
   whitespace: the page as written is indented, the app's HTML isn't, and the indent paired with an element would
   replace it, so the reader's first switch wouldn't animate. In preformatted text (a code block) every space is
   the text's own, so none is left out there. */
function morphKids(n) {
  const kept = n.closest?.('pre') != null;
  return [...n.childNodes].filter(c => kept || c.nodeType !== Node.TEXT_NODE || c.data.trim() !== '');
}
function morphNode(a, b) {
  if (a.nodeType !== b.nodeType || a.nodeName !== b.nodeName) { a.replaceWith(b.cloneNode(true)); return; }
  if (a.nodeType === Node.TEXT_NODE) { if (a.data !== b.data) a.data = b.data; return; }
  if (a.nodeType !== Node.ELEMENT_NODE) return;
  for (const { name } of [...a.attributes]) if (!b.hasAttribute(name)) a.removeAttribute(name);
  for (const { name, value } of [...b.attributes]) if (a.getAttribute(name) !== value) a.setAttribute(name, value);
  const ak = morphKids(a), bk = morphKids(b);
  for (let i = 0; i < bk.length; i++) i < ak.length ? morphNode(ak[i], bk[i]) : a.appendChild(bk[i].cloneNode(true));
  for (let i = bk.length; i < ak.length; i++) ak[i].remove();
  if (a instanceof HTMLInputElement) a.checked = b.hasAttribute('checked');
  if (a instanceof HTMLSelectElement) {
    const chosen = [...b.options].find(o => o.hasAttribute('selected'));
    if (chosen) a.value = chosen.value;
  }
}
function morphMain(html) {
  const main = document.querySelector('main');
  const next = document.createElement('main');
  next.innerHTML = html;
  morphNode(main, next);
}
""".}
proc setMain(html: cstring) {.importjs: "morphMain(#)".}
  ## Shows the page's HTML, changing only what differs from what's shown.
proc setTitle(title: cstring) {.importjs: "document.title = #".}
proc siteName(): cstring {.importjs: "(document.querySelector('meta[name=application-name]')?.content ?? ''@)".}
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

proc selection(e: Event): cstring {.importjs: "(e => e.target instanceof HTMLSelectElement || " &
  "e.target instanceof HTMLInputElement ? e.target.dataset.selection ?? null : null)(#)".}
proc chosen(e: Event): cstring {.importjs: "(e => e.target.type === 'checkbox' ? " &
  "(e.target.checked ? e.target.dataset.on : e.target.dataset.off) : e.target.value)(#)".}
proc tapped(e: Event): Element {.importjs: "(e => e.target instanceof Element ? " &
  "e.target.closest('button[data-selection]') : null)(#)".}
proc selection(b: Element): cstring {.importjs: "#.dataset.selection".}
proc value(b: Element): cstring {.importjs: "#.dataset.value".}

type Screen = object
  ## The web app's view model: the page's path, and its HTML and title as the data has it.
  path, html, title: string

var core: Core[Screen]

proc send(m: Message) =
  ## Hands a message to whoever listens on the page, e.g. the devtools extension.
  emit("devtools:out", cstring(encode(m)))

proc routePath(router: Router, path: string): Option[string] =
  let last = path[path.rfind('/') + 1 .. ^1]
  let name = if last == "": "index.html" else: last
  for page in router.pages:
    if file(page.path) == name: return some(page.path)

var show: proc (screen: Screen)

proc dispatch*(m: Msg) =
  ## The shell's side of the Elm loop: the core applies the message, the change goes to peers (e.g. the devtools),
  ## and the shell does what the core asks, each request by its kind: render, the new view model shown.
  let requests = core.update(m)
  send(core.patch)
  for r in requests:
    case r.kind
    of render: show(core.view)

proc screen(router: Router): proc (db: Db): Screen =
  ## The core's view: the page the data names (drawn: the one at its path, unless it names another), drawn from
  ## the data, at its path.
  result = proc (db: Db): Screen =
    let now = current(db)
    for page in router.pages:
      if page.path == drawn(db):
        return Screen(path: now, html: shownHtml(router, page, db), title: documentTitle(router, page, db, $siteName()))
    Screen(path: now)

proc shower(router: Router, base, shown: string): proc (screen: Screen) =
  ## How the shell shows a view model: the page's HTML, and for a new page its address (base is the site's
  ## folder in it); each screen scrolled where it was, a page newly opened at the top.
  var shown = shown
  result = proc (screen: Screen) =
    setMain(cstring(screen.html))
    if screen.title != "": setTitle(cstring(screen.title))
    var pushed = false
    if screen.path != shown:
      if routePath(router, $pathname()) != some(screen.path):
        pushState(cstring(base & file(screen.path)))
        pushed = true
      shown = screen.path
    shownScreen(cstring(screen.path), pushed)

proc start*(router: Router) =
  ## Runs the app: the page in the address bar, served as written, is already shown.
  core = initCore(screen(router), id = uint64(randomId()))
  let first = routePath(router, $pathname())
  # the site's folder: the address without the first page's file
  var base = $pathname()
  if first.isSome and base.endsWith(file(first.get)): base.setLen(base.len - file(first.get).len)
  show = shower(router, base, first.get(""))
  if first.isSome: dispatch(navigate(first.get))

  windowObject().addEventListener("devtools:in", proc (e: Event) =
    let m = decode($e.detail)
    if m.isSome:
      let reply = core.source.answer(m.get)
      if reply.isSome: send(reply.get))

  # facts from a tool, as a list of {"a": attribute, "v": value} ("e", the entity, 0 if not given): the web's side
  # of the protocol every platform's app takes them by (see platform/protocol), sent by platform_web's browser.mjs
  windowObject().addEventListener("stack:facts", proc (e: Event) =
    var m: Msg
    for f in parseJson($e.detail):
      let v = f["v"]
      let value = case v.kind
        of JBool: value(v.getBool)
        of JInt: value(int64(v.getInt))
        else: value(v.getStr)
      m.facts.add datom(Entity(f{"e"}.getInt(0)), f["a"].getStr, value)
    dispatch(m))

  documentObject().addEventListener("click", proc (e: Event) =
    if e.defaultPrevented or not e.plainLeftClick: return
    # a button sets what it names to its value
    let b = e.tapped
    if not b.isNil:
      dispatch(attributeNamed[string]($b.selection).msg($b.value))
      return
    let a = e.anchor
    if a.isNil or a.target != "" or a.origin != origin(): return
    let path = routePath(router, $a.pathname)
    if path.isSome:
      e.preventDefault()
      dispatch(navigate(path.get)))

  documentObject().addEventListener("change", proc (e: Event) =
    # a picker sets what it chooses to the option chosen, a toggle to its on or off
    let name = e.selection
    if not name.isNil: dispatch(attributeNamed[string]($name).msg($e.chosen)))

  windowObject().addEventListener("popstate", proc (e: Event) =
    let path = routePath(router, $pathname())
    if path.isSome: dispatch(navigate(path.get)))
