## File-based routes. Each `name.nim` in an app folder is a page at /name (index.nim is /), with a `page*(): View`
## proc. Two macros turn the folder into typed routes:
##
##   routes.nim:  routeEnum("app")   the `Route` enum and its paths; pages import this to link to each other
##   main.nim:    routePages("app")  imports the pages, and defines view(Route) and router()
import std/[algorithm, macros, options, os, strutils]
import data, ui

type
  Page* = object
    path*: string
    view*: View
  Router* = object
    pages*: seq[Page]

proc page*(path: string, view: View): Page = Page(path: path, view: view)
proc router*(pages: openArray[Page]): Router = Router(pages: @pages)

proc link*[R](to: R, child: View): View =
  ## A link to a typed route: anything with a `path` proc, like the enum routeEnum makes.
  mixin path
  View(kind: "link", props: @[("to", path(to))], children: @[child])

const nav: Entity = 0

proc navigate*(db: Db, path: string): Db = db.transact([datom(nav, "router/path", value(path))])

proc current*(db: Db): string =
  let v = db.get(nav, "router/path")
  if v.isSome and v.get.kind == vkStr: v.get.s else: "/"

# ---- the macros ----

proc pageNames(dir: string): seq[string] =
  for kind, p in walkDir(dir):
    if kind in {pcFile, pcLinkToFile} and p.endsWith(".nim"): result.add p.extractFilename.changeFileExt("")
  result.sort()
  if result.len == 0: error("no pages in " & dir)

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
  ## type Route* {.pure.} = enum <page names>, with path(Route): string and allRoutes.
  let names = pageNames(folder(dir))
  let enumTy = nnkEnumTy.newTree(newEmptyNode())
  for name in names: enumTy.add ident(name)
  result = newStmtList(
    nnkTypeSection.newTree(nnkTypeDef.newTree(
      nnkPragmaExpr.newTree(postfix(ident"Route", "*"), nnkPragma.newTree(ident"pure")), newEmptyNode(), enumTy)),
    newProc(postfix(ident"path", "*"), [ident"string", newIdentDefs(ident"r", ident"Route")],
            newStmtList(routeCase(names, proc (name: string): NimNode = newLit(pathOf(name))))))
  result.add parseStmt("const allRoutes* = block:\n  var all: seq[Route]\n  for r in Route: all.add r\n  all")

macro routePages*(dir: untyped): untyped =
  ## Imports every page as <name>Page, then defines view(Route): View and router(): Router.
  let base = folder(dir)
  let names = pageNames(base)
  result = newStmtList()
  for name in names:
    result.add nnkImportStmt.newTree(nnkInfix.newTree(ident"as", newLit(base / name), ident(name & "Page")))
  result.add newProc(postfix(ident"view", "*"), [ident"View", newIdentDefs(ident"r", ident"Route")],
    newStmtList(routeCase(names, proc (name: string): NimNode =
      newCall(nnkDotExpr.newTree(ident(name & "Page"), ident"page")))))
  result.add parseStmt("proc router*(): Router =\n  var pages: seq[Page]\n" &
                       "  for r in allRoutes: pages.add page(path(r), view(r))\n  router(pages)")
