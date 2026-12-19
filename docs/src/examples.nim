## ui's and the router's primitives as the docs show them, read from their files: each one's doc comment and its runnableExamples,
## as code (the Nim, and the HTML and SwiftUI it becomes) and as `example`, a component with each example as a
## branch, chosen by its model, ExampleModel, a bool for each, compiled in like any view, so it is drawn natively
## on every platform. An example ends with `let view = ...`, the view it shows. nim doc runs
## the same examples, so they stay working. app/primitive_page.nim shows each on its page.
##
## Each example's code in a platform's language is the platform's, one of the app's (see main.nim).
import std/[algorithm, macros, os, strutils, tables]
import ui, router, app

type
  Example* = object
    id*: string              ## the primitive's name and the example's number, text-0: exampleModel(id) shows it
    code*: seq[string]       ## its lines, without imports, with the view rather than let view =
    view: proc (): View      ## its component
    shape: Shape             ## its component's structure, which a platform may write its code from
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
  ## nameNExample; `let primitives*`, their docs, with each example's code, its component and its shape, in the
  ## group's order; ExampleModel, a bool for each example, and exampleModel(id), the one that shows it; and the
  ## example component, which shows the example whose bool is set.
  var files: seq[(string, string)]
  for (group, dir) in groups:
    var inGroup: seq[string]
    for kind, p in walkDir(parentDir(currentSourcePath()) / dir):  # walkDir, unlike fileExists, works in JavaScript
      if p.endsWith(".nim"): inGroup.add p
    inGroup.sort()
    for f in inGroup: files.add (group, f)
  result = newStmtList()
  var docs = nnkBracket.newTree()
  var fields = nnkRecList.newTree()
  var branches = nnkIfExpr.newTree()
  var setters = nnkCaseStmt.newTree(ident"id")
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
      let field = ident(name & $i)  # text0
      fields.add newIdentDefs(postfix(field, "*"), ident"bool")
      branches.add nnkElifExpr.newTree(newDotExpr(ident"m", field), newCall(ident(component)))
      setters.add nnkOfBranch.newTree(newLit(id), newAssignment(newDotExpr(ident"result", field), ident"true"))
    docs.add nnkObjConstr.newTree(ident"PrimitiveDoc",
      newColonExpr(ident"name", newLit(name)), newColonExpr(ident"group", newLit(group)),
      newColonExpr(ident"doc", newLit(doc)),
      newColonExpr(ident"examples", prefix(exampleList, "@")))
  branches.add nnkElseExpr.newTree(newCall(ident"text", newLit("")))
  setters.add nnkElse.newTree(nnkDiscardStmt.newTree(newEmptyNode()))
  result.add newLetStmt(postfix(ident"primitives", "*"), prefix(docs, "@"))
  # type ExampleModel* = object
  #   text0*: bool ...
  result.add nnkTypeSection.newTree(nnkTypeDef.newTree(postfix(ident"ExampleModel", "*"), newEmptyNode(),
    nnkObjectTy.newTree(newEmptyNode(), newEmptyNode(), fields)))
  # proc exampleModel*(id: string): ExampleModel = (case id of "text-0": result.text0 = true ...)
  result.add newProc(postfix(ident"exampleModel", "*"), [ident"ExampleModel", newIdentDefs(ident"id", ident"string")],
                     newStmtList(setters))
  # proc example*(m: ExampleModel): View {.component.} = vstack(if m.text0: text0Example() elif ...), as a
  # component gives one view
  result.add newProc(postfix(ident"example", "*"), [ident"View", newIdentDefs(ident"m", ident"ExampleModel")],
                     newStmtList(newCall(ident"vstack", branches)), pragmas = nnkPragma.newTree(ident"component"))

proc codeLines(code: string): seq[string] = code.strip.splitLines

examplesIn([("Primitives", "../../packages/ui/src/ui/primitives"),
            ("Router", "../../packages/router/src/router/primitives")])

proc inGroup*(group: string): seq[PrimitiveDoc] =
  ## The group's primitives, as the sidebar lists them.
  for p in primitives:
    if p.group == group: result.add p

var written: Table[(string, string), seq[string]]
  ## Each example's code in each platform's language, by the example's id and the language, once it is asked for.

proc lines*(e: Example, language: string): seq[string] =
  ## The example's code in a language: Nim, or one of the app's platforms', as the platform writes it.
  if (e.id, language) notin written:
    written[(e.id, language)] = e.code
    for p in platforms():
      if p.language == language: written[(e.id, language)] = codeLines(p.code(e.view(), e.shape))
  written[(e.id, language)]

proc path*(p: PrimitiveDoc): string = "/" & p.name

const windows = ["sidebar", "split_view"]
  ## The primitives whose examples are a window's whole view. Drawn in a docs page, one would be a split view in the
  ## docs' own, whose sidebar shares its facts: each is drawn in a window of its own instead, its page
  ## /window-<id> (app/window_page.nim), and its box shows that window's screenshot, on every platform, as shadcn's docs
  ## show a sidebar.

proc windowed*(name: string): bool = name in windows
  ## Whether the primitive's examples are each a window's whole view.


proc primitive*(name: string): PrimitiveDoc =
  for p in primitives:
    if p.name == name: return p
  raise newException(KeyError, "no primitive " & name)
