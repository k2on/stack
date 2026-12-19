## File-based routes, as in Expo Router. Each `name.nim` in an app folder is a page at /name (index.nim is /), with
## a `page*(): View` proc. A `[param].nim` is a dynamic page at /<value> for each value its `staticParams*():
## seq[string]` gives, with `page*(param: string): View` showing one (or `page*(db: Db, param: string)`). And
## layout.nim, if there is one, has `layout*(db: Db, page: View): View`, which wraps every page (a header, a
## sidebar, the theme in use). Two macros turn the folder into typed routes:
##
##   routes.nim:  routeEnum("app")   the `Route` enum, its paths and toProp, so pages can link to a Route
##   main.nim:    routePages("app")  imports the pages and the layout, and defines view(Route, Db) and router()
##
## Every proc returning View in a page or the layout is a component (see ui), with no pragma, unless it is marked
## {.plain.}: a page is plain Nim, so editors check it as it is, and routePages compiles it as components. Errors
## point at the page itself. The layout's page is a View param, a slot, so each platform can draw every page and
## the layout natively (router_platform_apple: a SwiftUI struct each), while the path is the router's on all of them.
import std/[algorithm, hashes, macros, options, os, sequtils, strutils]
import data, ui
import router/schema
export data, schema  # its API is in data's terms: navigate is a Msg, current reads a Db

# The router's views, a file each, which each router platform draws: link, splitView and sidebar.
importFolder("router/primitives", exported = true)

type
  Page* = object
    path*: string
    view*: proc (db: Db): View  ## the page, from the app's data
  Layout* = proc (db: Db, page: View): View
    ## What every page is shown in, from the app's data: a header, or the theme in use.
  Router* = object
    pages*: seq[Page]
    layout*: Layout  ## nil for none
    # for platforms that draw each page natively (router_platform_apple), from routePages:
    screen*: proc (db: Db): string
      ## the screen as data's binary format: the path shown, a splitView's columns shown, the layout's model, if
      ## there's a layout, then the page's index in pageTypes and its model, or pageTypes.len for a path with no page
    pageTypes*: seq[string]  ## the type name of each page's component (IndexPage: IndexPageModel, IndexPageView)
    hasLayout*: bool         ## whether the screen starts with the layout's model (LayoutModel, LayoutView)
    shapes*: seq[Shape]      ## every component's shape, the pages', the layout's and the ones they show


proc page*(path: string, view: proc (db: Db): View): Page = Page(path: path, view: view)
proc page*(path: string, view: View): Page = Page(path: path, view: proc (db: Db): View = view)
  ## A page that is the same whatever the data.
proc router*(pages: openArray[Page], layout: Layout = nil): Router = Router(pages: @pages, layout: layout)

proc show*(router: Router, page: Page, db: Db): View =
  ## The page as the data has it, in the layout. It draws the data it is given and nothing else: a page drawn ahead
  ## of time is given the data it starts with (opened).
  result = page.view(db)
  if router.layout != nil: result = router.layout(db, result)

proc opened*(page: Page): Db = Db().update(location.msg(page.path))
  ## The data a page starts with when it is drawn ahead of time, a site's page or the views a screenshot marks: the
  ## app at its path, so the layout knows which page it holds.

proc navigate*(to: string): Msg = location.msg(to)
  ## The message to show the page at a path. A split view on a phone shows it over the list, as a link pushes it,
  ## because the path is newer than its back button (see split_view's compact).

proc current*(db: Db): string = db.latest(location, "/")
  ## The path shown.

proc drawn*(db: Db): string = db.latest(window, current(db))
  ## The path of the page drawn: the one at the path shown, unless the data names another (router/window).

# ---- the macros ----

proc pageNames(dir: string): seq[string] =
  for kind, p in walkDir(dir):
    let name = p.extractFilename.changeFileExt("")
    if kind in {pcFile, pcLinkToFile} and p.endsWith(".nim") and name != "layout" and not name.startsWith("["):
      result.add name
  result.sort()

proc dynamicNames(dir: string): seq[string] =
  ## The params of the folder's dynamic pages: component for [component].nim.
  for kind, p in walkDir(dir):
    let name = p.extractFilename.changeFileExt("")
    if kind in {pcFile, pcLinkToFile} and p.endsWith(".nim") and name.startsWith("[") and name.endsWith("]"):
      result.add name[1 .. ^2]
  result.sort()

proc folder(dir: NimNode): string =
  ## The page folder, relative to the module that calls the macro.
  if dir.kind notin {nnkStrLit, nnkRStrLit, nnkTripleStrLit}: error("expected the page folder as a string literal", dir)
  parentDir(dir.lineInfoObj.filename) / dir.strVal

proc pathOf(name: string): string = (if name == "index": "/" else: "/" & name)

proc routeCase(names: seq[string], body: proc (name: string): NimNode): NimNode =
  ## case r of Route.<name>: <body(name)> ...
  result = nnkCaseStmt.newTree(ident"r")
  for name in names:
    result.add nnkOfBranch.newTree(nnkDotExpr.newTree(ident"Route", ident(name)), body(name))

macro routeEnum*(dir: untyped): untyped =
  ## type Route* {.pure.} = enum <page names>, with path(Route): string, toProp (the path, so a Route can be a
  ## link's `to`) and allRoutes.
  let names = pageNames(folder(dir))
  let enumTy = nnkEnumTy.newTree(newEmptyNode())
  for name in names: enumTy.add ident(name)
  result = newStmtList(
    nnkTypeSection.newTree(nnkTypeDef.newTree(
      nnkPragmaExpr.newTree(postfix(ident"Route", "*"), nnkPragma.newTree(ident"pure")), newEmptyNode(), enumTy)),
    newProc(postfix(ident"path", "*"), [ident"string", newIdentDefs(ident"r", ident"Route")],
            newStmtList(routeCase(names, proc (name: string): NimNode = newLit(pathOf(name))))))
  result.add parseStmt("proc toProp*(r: Route): string = path(r)")
  # a link to a Route, as a component call (linkModel) or directly
  result.add newProc(postfix(ident"linkModel", "*"), [bindSym"LinkModel", newIdentDefs(ident"to", ident"Route")],
                     newCall(bindSym"linkModel", newCall(ident"path", ident"to")))
  result.add newProc(postfix(ident"link", "*"), [bindSym"View", newIdentDefs(ident"to", ident"Route"),
                                                newIdentDefs(ident"child", bindSym"View")],
                     newCall(bindSym"link", newCall(ident"path", ident"to"), ident"child"))
  result.add parseStmt("const allRoutes* = block:\n  var all: seq[Route]\n  for r in Route: all.add r\n  all")

proc absolute(n: NimNode, dir: string): NimNode =
  ## An import of a module path relative to the page (../routes), as an absolute path.
  case n.kind
  of nnkInfix:
    if n[0].eqIdent("as"):
      n[1] = absolute(n[1], dir)
      return n
    let path = n.repr.replace(" ", "")
    if not path.startsWith("."): return n
    if n[2].kind == nnkBracket:  # ../[a, b]
      result = nnkBracket.newTree()
      for m in n[2]: result.add newLit(normalizedPath(dir / n[1].repr.replace(" ", "") / m.repr))
      return
    newLit(normalizedPath(dir / path))
  of nnkPrefix, nnkStrLit:
    if n.kind == nnkPrefix and n[1].kind == nnkBracket:  # ../[a, b]
      result = nnkBracket.newTree()
      for m in n[1]: result.add newLit(normalizedPath(dir / n[0].strVal / m.repr))
      return
    let path = (if n.kind == nnkStrLit: n.strVal else: n.repr.replace(" ", ""))
    if path.startsWith("."): newLit(normalizedPath(dir / path)) else: n
  else: n

proc pageCode(file: string): NimNode =
  ## The page's code, with imports of paths relative to the page made absolute.
  result = parseStmt(staticRead(file), file)
  let dir = parentDir(file)
  for i in 0 ..< result.len:
    let st = result[i]
    case st.kind
    of nnkImportStmt, nnkIncludeStmt:
      var paths = st.kind.newTree()
      for m in st:
        let a = absolute(m, dir)
        if a.kind == nnkBracket:
          for x in a: paths.add x
        else: paths.add a
      paths.copyLineInfo(st)
      result[i] = paths
    of nnkFromStmt, nnkImportExceptStmt: st[0] = absolute(st[0], dir)
    else: discard

proc isPlain(def: NimNode): bool =
  for p in def.pragma:
    if p.eqIdent("plain"): return true

proc isComponent(st: NimNode): bool = isViewProc(st) and not isPlain(st)

proc pageType(file: string): string =
  ## The type name of a page file's `page` component: IndexPage for index.nim, ComponentPage for [component].nim.
  var name = file.extractFilename.changeFileExt("").strip(chars = {'[', ']'})
  name[0] = name[0].toUpperAscii
  name & "Page"

macro pageBody*(file: static string): untyped =
  ## The page's code after its imports, with every proc returning View made a component. The layout's page, a View,
  ## is a slot (see ui's components), and each page's `page` is named after its file (IndexPageModel).
  result = newStmtList()
  let code = pageCode(file)
  var views: seq[string]
  for st in code:
    if isComponent(st): views.add procName(st)
  for st in code:
    if st.kind in {nnkImportStmt, nnkFromStmt, nnkImportExceptStmt}: continue
    if isComponent(st):
      let typeName = if procName(st) == "page": pageType(file) else: ""
      result.add viewComponent(st, views, typeName = typeName)
    else: result.add st

macro pageModule*(file: static string): untyped =
  ## A page's code, with every proc returning View made a component. It is read from the page file, so errors in it
  ## point there. The page's imports come first, and the components after them, so they know the primitives,
  ## and modifiers the page imports.
  result = newStmtList()
  # the components replace calls to primitives with their data, so an import a page needs can look unused
  result.add parseStmt("{.warning[UnusedImport]: off.}")
  for st in pageCode(file):
    if st.kind in {nnkImportStmt, nnkFromStmt, nnkImportExceptStmt}: result.add st
  result.add newCall(bindSym"pageBody", newLit(file))

proc screenHead*(db: Db): tuple[path, columns, compact: string] = (current(db), columns(db), compact(db))
  ## What a screen starts with, for platforms that draw each page natively: the path shown, and a split view's
  ## columns shown and its column where it has room for one.

proc member(module: string, name: string): NimNode = newDotExpr(ident(module), ident(name))
  ## module.name: a page module's proc, by name, left for the module to resolve.

proc whenCompiles(call, otherwise: NimNode): NimNode =
  ## when compiles(call): call else: otherwise, for a page that may or may not take the data.
  nnkWhenStmt.newTree(nnkElifBranch.newTree(newCall(ident"compiles", call), call), nnkElse.newTree(otherwise))

macro routePages*(dir: untyped): untyped =
  ## Imports every page as <name>Page, each dynamic page as <param>Page, and layout.nim, if there is one, as
  ## appLayout, then defines view(Route, Db): View, and router(): Router, in the layout, and router(layout): Router.
  ## A page is `page*(db: Db): View` if it shows the app's data, else `page*(): View`. Each page comes in through a
  ## module in the user's cache folder that runs pageModule on it.
  let base = folder(dir)
  let names = pageNames(base)
  let dynamic = dynamicNames(base)
  if names.len + dynamic.len == 0: error("no pages in " & base)
  let stubs = getEnv("XDG_CACHE_HOME", getHomeDir() / ".cache") / "nim" / "router-pages" / $abs(hash(base))
  discard staticExec("mkdir -p '" & stubs & "'")
  var hasLayout = false  # walkDir, unlike fileExists, works when compiling to JavaScript
  for _, p in walkDir(base): hasLayout = hasLayout or p.extractFilename == "layout.nim"
  result = newStmtList()
  if names.len > 0:
    # the Route enum, from routes.nim beside the module that calls this (see routeEnum)
    let routes = parentDir(dir.lineInfoObj.filename) / "routes.nim"
    var found = false
    for _, p in walkDir(routes.parentDir): found = found or p == routes
    if not found: error("no routes.nim beside this file, with routeEnum(" & newLit(dir.strVal).repr & ")", dir)
    result.add nnkImportStmt.newTree(newLit(routes.changeFileExt("")))
  let files = names.mapIt((it, it & "Page")) & dynamic.mapIt("[" & it & "]").mapIt((it, it[1 .. ^2] & "Page")) &
              (if hasLayout: @[("layout", "appLayout")] else: @[])
  for (name, alias) in files:
    let stub = stubs / alias & ".nim"
    writeFile(stub, "from router import pageModule, pageBody\npageModule(" & newLit(base / name & ".nim").repr & ")\n")
    result.add nnkImportStmt.newTree(nnkInfix.newTree(ident"as", newLit(stub.changeFileExt("")), ident(alias)))
  if names.len > 0:
    result.add newProc(postfix(ident"view", "*"), [bindSym"View", newIdentDefs(ident"r", ident"Route"),
                                                  newIdentDefs(ident"db", bindSym"Db")],
      newStmtList(routeCase(names, proc (name: string): NimNode =
        let page = nnkDotExpr.newTree(ident(name & "Page"), ident"page")
        # the page with the data if it takes it
        nnkWhenStmt.newTree(nnkElifBranch.newTree(newCall(ident"compiles", newCall(page, ident"db")), newCall(page, ident"db")),
                            nnkElse.newTree(newCall(page))))))
  # router(): every page, then the screen, for platforms that draw each page natively: the screen's head, the
  # layout's model, the page's index in pageTypes and its model. After the imports, so allShapes has the pages'.
  let (pages, db, value, at, bytes) = (ident"pages", ident"db", ident"value", ident"at", ident"result")
  let (View, Db, Page) = (bindSym"View", bindSym"Db", bindSym"Page")
  var body = newStmtList(quote do:
    var `pages`: seq[`Page`])
  if names.len > 0:
    let (viewOf, route, path, allRoutes) = (ident"view", ident"Route", ident"path", ident"allRoutes")
    # each page's view made by a proc of its own, so each closure has its own route, not the loop's
    body.add quote do:
      proc routeView(r: `route`): proc (`db`: `Db`): `View` = (proc (`db`: `Db`): `View` = `viewOf`(r, `db`))
      for r in `allRoutes`: `pages`.add page(`path`(r), routeView(r))
  for param in dynamic:
    # a page for each value, showing that one
    let m = param & "Page"
    let shown = whenCompiles(newCall(member(m, "page"), db, value), newCall(member(m, "page"), value))
    let staticParams = newCall(member(m, "staticParams"))
    let viewOf = ident(param & "View")
    body.add quote do:
      proc `viewOf`(`value`: string): proc (`db`: `Db`): `View` = (proc (`db`: `Db`): `View` = `shown`)
      for v in `staticParams`: `pages`.add page("/" & v, `viewOf`(v))
  var screen = newStmtList(quote do:
    let `at` = drawn(`db`)
    putBinary(`bytes`, screenHead(`db`)))
  if hasLayout: screen.add newCall(bindSym"putBinary", bytes, newCall(member("appLayout", "layoutModel"), db))
  var pageTypes: seq[string]
  for name in names:
    let m = name & "Page"
    let (index, path) = (newLit(pageTypes.len), newLit(pathOf(name)))
    let model = whenCompiles(newCall(bindSym"putBinary", bytes, newCall(member(m, "pageModel"), db)),
                             newCall(bindSym"putBinary", bytes, newCall(member(m, "pageModel"))))
    screen.add quote do:
      if `at` == `path`:
        putVarint(`bytes`, `index`)
        `model`
        return
    pageTypes.add pageType(name)
  for param in dynamic:
    let m = param & "Page"
    let index = newLit(pageTypes.len)
    let staticParams = newCall(member(m, "staticParams"))
    let model = whenCompiles(newCall(bindSym"putBinary", bytes, newCall(member(m, "pageModel"), db, value)),
                             newCall(bindSym"putBinary", bytes, newCall(member(m, "pageModel"), value)))
    screen.add quote do:
      for `value` in `staticParams`:
        if `at` == "/" & `value`:
          putVarint(`bytes`, `index`)
          `model`
          return
    pageTypes.add pageType(param)
  let none = newLit(pageTypes.len)
  screen.add quote do:
    putVarint(`bytes`, `none`)
  let made = if hasLayout: newCall(bindSym"router", pages, member("appLayout", "layout"))
             else: newCall(bindSym"router", pages)
  let (types, layoutGiven) = (newLit(pageTypes), newLit(hasLayout))
  body.add quote do:
    result = `made`
    result.screen = proc (`db`: `Db`): string = `screen`
    result.pageTypes = `types`
    result.hasLayout = `layoutGiven`
    result.shapes = allShapes()
  let (routerT, routerId) = (bindSym"Router", ident"router")
  result.add newProc(postfix(routerId, "*"), [routerT], body)
  result.add quote do:
    proc `routerId`*(layout: Layout): `routerT` =
      result = `routerId`()
      result.layout = layout
