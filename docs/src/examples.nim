## ui's and the router's primitives as the docs show them, read from their files: each one's doc comment and its runnableExamples,
## as code (the Nim, and the HTML and SwiftUI it becomes) and as `example(id)`, a component with each example as a
## branch, compiled in like any view, so
## it is drawn natively on every platform. An example ends with `let view = ...`, the view it shows. nim doc runs
## the same examples, so they stay working. app/[component].nim shows each on its page.
##
## The platforms the docs show are main.nim's, given to `docs`: each one's code for each example, and where its
## screenshots of them are.
import std/[algorithm, macros, os, strutils, tables]
import ui, router, platform

type
  Example* = object
    id*: string              ## its branch of example(id): the primitive's name and the example's number, text-0
    code*: seq[string]       ## its lines, without imports, with the view rather than let view =
    view: proc (): View      ## its component
    shape: Shape             ## its component's structure, which a platform may write its code from
    written: Table[string, seq[string]]  ## its code in each platform's language (see docs)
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
  ## nameNExample; `var primitives*`, their docs, with each example's code, its component and its shape, in the
  ## group's order; and the example component.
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
        newColonExpr(ident"code", newLit(code)), newColonExpr(ident"view", ident(component)),
        newColonExpr(ident"shape", ident(component & "Shape")))
      branches.add nnkOfBranch.newTree(newLit(id), newCall(ident(component)))
    docs.add nnkObjConstr.newTree(ident"PrimitiveDoc",
      newColonExpr(ident"name", newLit(name)), newColonExpr(ident"group", newLit(group)),
      newColonExpr(ident"doc", newLit(doc)),
      newColonExpr(ident"examples", prefix(exampleList, "@")))
  branches.add nnkElse.newTree(newCall(ident"text", newLit("")))
  result.add nnkVarSection.newTree(newIdentDefs(postfix(ident"primitives", "*"), newEmptyNode(), prefix(docs, "@")))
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
  ## The example's code in a language: Nim, or a platform's (see docs).
  e.written.getOrDefault(language, e.code)

proc path*(p: PrimitiveDoc): string = "/" & p.name

const windows = ["sidebar", "split_view"]
  ## The primitives whose examples are a window's whole view. Drawn in a docs page, one would be a split view in the
  ## docs' own, whose sidebar shares its facts: each is drawn in a window of its own instead, its page
  ## /window-<id> (app/[window].nim), and its box shows that window's screenshot, on every platform, as shadcn's docs
  ## show a sidebar.

proc windowed*(name: string): bool = name in windows
  ## Whether the primitive's examples are each a window's whole view.


proc primitive*(name: string): PrimitiveDoc =
  for p in primitives:
    if p.name == name: return p
  raise newException(KeyError, "no primitive " & name)

var
  platforms*: seq[Platform]
    ## The platforms whose code the docs show, in the picker's order (see docs).
  here*: Platform
    ## The platform the docs are drawn on, whose examples they draw themselves.
  homes: Table[string, string]
    ## Where each platform's screenshots are, by its id.

proc docs*(shown: openArray[tuple[platform: Platform, screenshots: string]], drawnOn: Platform) =
  ## The docs' platforms, each with where its screenshots are, a folder of a folder for each device (the site's, or a
  ## URL); drawnOn, the one these docs are drawn on. Each example's code in each one's language is written now.
  for (p, screenshots) in shown:
    platforms.add p
    homes[p.id] = screenshots
  here = drawnOn
  for doc in primitives.mitems:
    for e in doc.examples.mitems:
      for p in platforms: e.written[p.language] = codeLines(p.code(e.view(), e.shape))

proc platformFor*(language: string): Platform =
  ## The platform whose code is in the language; for Nim, this one.
  for p in platforms:
    if p.language == language: return p
  here

type ExampleScreenshot* = tuple[device, name, source: string]
  ## A screenshot of an example as a device draws it: the device's id and name, and the image's source.

proc screenshots*(id, language: string): seq[ExampleScreenshot] =
  ## The screenshots of the example on each device of the platform whose code is shown, or for Nim this one's, for an
  ## example it doesn't draw in the page (see windowed): its box's, named by its id, or a windowed one's window's,
  ## named after its page, /window-<id> (see screenshots).
  let p = platformFor(language)
  let name = if windowed(id[0 ..< id.rfind('-')]): "window-" & id else: id
  for d in p.devices: result.add (d.id, d.name, homes.getOrDefault(p.id) & d.id & "/" & name & "@2x.png")

proc screenshot*(id, language, device: string): ExampleScreenshot =
  ## The device's screenshot of the example, for the language's platform, or the first there is.
  let all = screenshots(id, language)
  for p in all:
    if p.device == device: return p
  if all.len > 0: all[0] else: ("", "", "")
