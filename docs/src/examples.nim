## ui's and the router's primitives as the docs show them, read from their files: each one's doc comment and its runnableExamples,
## as code (the Nim, and the HTML and SwiftUI it becomes) and as `example(id)`, a component with each example as a
## branch, compiled in like any view, so
## it is drawn natively on every platform. An example ends with `let view = ...`, the view it shows. nim doc runs
## the same examples, so they stay working. app/[component].nim shows each on its page.
import std/[algorithm, macros, os, strutils]
import ui, ui_platform_web, ui_platform_apple, router, router_platform_web, router_platform_apple
import platform_apple, platform_web

type
  Example* = object
    id*: string              ## its branch of example(id): the primitive's name and the example's number, text-0
    code*: seq[string]       ## its lines, without imports, with the view rather than let view =
    html*: seq[string]       ## the HTML it renders as
    swift*: seq[string]      ## the SwiftUI view it generates
  PrimitiveDoc* = object
    name*: string
    group*: string           ## the sidebar's group it is in: Primitives, ui's, or Router, the router's
    doc*: string             ## the file's doc comment, as one paragraph
    examples*: seq[Example]

proc parse(source: string): tuple[doc: string, examples: seq[seq[string]]] =
  ## The doc comment at the top, and the lines of each runnableExamples block, dedented, without imports.
  var lines = source.splitLines
  var i = 0
  var doc: seq[string]
  while i < lines.len and lines[i].startsWith("##"):
    doc.add lines[i].strip(trailing = false, chars = {'#'}).strip
    inc i
  result.doc = doc.join(" ")
  while i < lines.len:
    if lines[i] == "runnableExamples:":
      var code: seq[string]
      inc i
      while i < lines.len and (lines[i] == "" or lines[i].startsWith("  ")):
        if not lines[i].strip.startsWith("import "): code.add(if lines[i] == "": "" else: lines[i][2 .. ^1])
        inc i
      while code.len > 0 and code[^1] == "": code.setLen(code.len - 1)
      for line in code.mitems:  # the view, which may go on over the lines after
        if line.startsWith("let view = "): line = line["let view = ".len .. ^1]
      result.examples.add code
    else: inc i

macro examplesIn(groups: static openArray[(string, string)]): untyped =
  ## For every primitive in each group's folder (relative to this file): a component for each of its examples,
  ## nameNExample; `let primitives*`, their docs, with each example's code as Nim, HTML and SwiftUI, in the group's
  ## order; and the example component. The Router group's code is drawn with the router's rules, which draw its
  ## sidebar and split view as well as ui's views.
  var files: seq[(string, string)]
  for (group, dir) in groups:
    var inGroup: seq[string]
    for kind, p in walkDir(parentDir(currentSourcePath()) / dir):  # walkDir, unlike fileExists, works in JavaScript
      if p.endsWith(".nim"): inGroup.add p
    inGroup.sort()
    for f in inGroup: files.add (group, f)
  result = newStmtList()
  var docs = nnkBracket.newTree()
  var branches = nnkCaseStmt.newTree(ident"id")
  for (group, f) in files:
    let routed = group == "Router"
    let name = f.extractFilename.changeFileExt("")
    let (doc, examples) = parse(staticRead(f))
    var exampleList = nnkBracket.newTree()
    for i, code in examples:
      let id = name & "-" & $i
      let component = name & $i & "Example"
      # proc spacer0Example(): View {.component.} = <the example>
      result.add newProc(ident(component), [ident"View"], parseStmt(code.join("\n")),
                         pragmas = nnkPragma.newTree(ident"component"))
      exampleList.add nnkObjConstr.newTree(ident"Example", newColonExpr(ident"id", newLit(id)),
        newColonExpr(ident"code", newLit(code)),
        newColonExpr(ident"html", newCall(ident"codeLines", newCall(ident"pretty",
          if routed: newCall(ident"html", newCall(ident(component)), newLit("/"))
          else: newCall(ident"html", newCall(ident(component)))))),
        newColonExpr(ident"swift", newCall(ident"codeLines",
          if routed: newCall(ident"swiftView", ident(component & "Shape"),
                             newDotExpr(ident"router_platform_apple", ident"rules"))
          else: newCall(ident"swiftView", ident(component & "Shape")))))
      branches.add nnkOfBranch.newTree(newLit(id), newCall(ident(component)))
    docs.add nnkObjConstr.newTree(ident"PrimitiveDoc",
      newColonExpr(ident"name", newLit(name)), newColonExpr(ident"group", newLit(group)),
      newColonExpr(ident"doc", newLit(doc)),
      newColonExpr(ident"examples", prefix(exampleList, "@")))
  branches.add nnkElse.newTree(newCall(ident"text", newLit("")))
  result.add newLetStmt(postfix(ident"primitives", "*"), prefix(docs, "@"))
  # proc example*(id: string): View {.component.} = vstack(case id of "text-0": text0Example() ...), as a
  # component gives one view
  result.add newProc(postfix(ident"example", "*"), [ident"View", newIdentDefs(ident"id", ident"string")],
                     newStmtList(newCall(ident"vstack", branches)), pragmas = nnkPragma.newTree(ident"component"))

proc codeLines(code: string): seq[string] = code.strip.splitLines

examplesIn([("Primitives", "../../packages/ui/src/ui/primitives"),
            ("Router", "../../packages/router/src/router/primitives")])

proc inGroup*(group: string): seq[PrimitiveDoc] =
  ## The group's primitives, as the sidebar lists them.
  for p in primitives:
    if p.group == group: result.add p

proc lines*(e: Example, language: string): seq[string] =
  ## The example's code in a language: nim, html or swift.
  case language
  of "html": e.html
  of "swift": e.swift
  else: e.code

proc path*(p: PrimitiveDoc): string = "/" & p.name

const windows = ["sidebar", "split_view"]
  ## The primitives whose examples are a window's whole view. Drawn in a docs page, one would be a split view in the
  ## docs' own, whose sidebar shares its facts: each is drawn in a window of its own instead, its page
  ## /window-<id> (app/[window].nim), and its box shows that window's picture, on every platform, as shadcn's docs
  ## show a sidebar.

proc windowed*(name: string): bool = name in windows
  ## Whether the primitive's examples are each a window's whole view.


proc primitive*(name: string): PrimitiveDoc =
  for p in primitives:
    if p.name == name: return p
  raise newException(KeyError, "no primitive " & name)

let platforms* = @[web, apple]
  ## The platforms whose code the docs show, in the picker's order.

let here* = when defined(appleCore): apple else: web
  ## The platform the docs are drawn on, whose examples they draw themselves.

proc platformFor*(language: string): Platform =
  ## The platform whose code is in the language; for Nim, this one.
  for p in platforms:
    if p.language == language: return p
  here

type Picture* = tuple[device, name, source: string]
  ## A picture of an example as a device draws it: the device's id and name, and the image's source.

const pictureBranch {.strdefine.} = "https://raw.githubusercontent.com/k2on/stack/pictures/"
  ## Where most platforms' pictures are: a branch of their own, one commit, replaced by each run of the workflow
  ## that takes them (see .github/workflows/apple.yml). -d:pictureBranch=<URL> takes them from elsewhere, as a
  ## preview of pictures not yet pushed.

proc home(p: Platform): string =
  ## Where the platform's pictures are: the web's on the site, taken by the Docs workflow as it builds it (shots/),
  ## the others' on the pictures branch.
  if p.id == web.id: "shots/" else: pictureBranch

proc pictures*(id, language: string): seq[Picture] =
  ## The pictures of the example on each device of the platform whose code is shown, or for Nim this one's, for an
  ## example it doesn't draw in the page (see windowed). Those on the pictures branch are there once the workflow
  ## that takes them has run after the site is up.
  let p = platformFor(language)
  for d in p.devices: result.add (d.id, d.name, home(p) & d.id & "/" & id & "@2x.png")

proc picture*(id, language, device: string): Picture =
  ## The device's picture of the example, for the language's platform, or the first there is.
  let all = pictures(id, language)
  for p in all:
    if p.device == device: return p
  if all.len > 0: all[0] else: ("", "", "")
