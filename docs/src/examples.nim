## ui's primitives as the docs show them, read from their files: each one's doc comment and its runnableExamples,
## as code and as `example(id)`, a component with each example's code as a branch, compiled in like any view, so
## it is drawn natively on every platform. An example ends with `let view = ...`, the view it shows. nim doc runs
## the same examples, so they stay working. app/[component].nim shows each on its page.
import std/[algorithm, macros, os, strutils]
import ui

type
  Example* = object
    id*: string              ## its branch of example(id): the primitive's name and the example's number, text-0
    code*: seq[string]       ## its lines, without imports, ending with the view rather than let view =
  PrimitiveDoc* = object
    name*: string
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
      if code.len > 0 and code[^1].startsWith("let view = "): code[^1] = code[^1]["let view = ".len .. ^1]
      result.examples.add code
    else: inc i

macro examplesIn(dir: static string): untyped =
  ## let primitives*, the docs of every primitive in the folder (relative to this file), and the example component.
  let base = parentDir(currentSourcePath()) / dir
  var files: seq[string]
  for kind, p in walkDir(base):  # walkDir, unlike fileExists, works when compiling to JavaScript
    if p.endsWith(".nim"): files.add p
  files.sort()
  var docs = nnkBracket.newTree()
  var branches = nnkCaseStmt.newTree(ident"id")
  for f in files:
    let name = f.extractFilename.changeFileExt("")
    let (doc, examples) = parse(staticRead(f))
    var exampleList = nnkBracket.newTree()
    for i, code in examples:
      let id = name & "-" & $i
      exampleList.add nnkObjConstr.newTree(ident"Example", newColonExpr(ident"id", newLit(id)),
                                           newColonExpr(ident"code", newLit(code)))
      branches.add nnkOfBranch.newTree(newLit(id), parseStmt(code.join("\n")))
    docs.add nnkObjConstr.newTree(ident"PrimitiveDoc",
      newColonExpr(ident"name", newLit(name)), newColonExpr(ident"doc", newLit(doc)),
      newColonExpr(ident"examples", prefix(exampleList, "@")))
  branches.add nnkElse.newTree(newCall(ident"text", newLit("")))
  result = newStmtList(newLetStmt(postfix(ident"primitives", "*"), prefix(docs, "@")))
  # proc example*(id: string): View {.component.} = vstack(case id of "text-0": text("Hello") ...), as a
  # component gives one view
  result.add newProc(postfix(ident"example", "*"), [ident"View", newIdentDefs(ident"id", ident"string")],
                     newStmtList(newCall(ident"vstack", branches)), pragmas = nnkPragma.newTree(ident"component"))

examplesIn("../../packages/ui/src/ui/primitives")

proc codeLine*(line: string): string =
  ## A line of code with its indentation as non-breaking spaces, which HTML keeps.
  let indent = line.len - line.strip(trailing = false).len
  "\u00A0".repeat(indent) & line.strip(trailing = false)

proc path*(p: PrimitiveDoc): string = "/" & p.name

proc primitive*(name: string): PrimitiveDoc =
  for p in primitives:
    if p.name == name: return p
  raise newException(KeyError, "no primitive " & name)
