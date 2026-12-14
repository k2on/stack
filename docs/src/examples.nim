## ui's primitives as the docs show them, read from their files: each one's doc comment, and its runnableExamples
## as code and as the view they make. An example ends with `let view = ...`, the view it shows. nim doc runs the
## same examples, so they stay working. app/[component].nim is a page for each.
import std/[algorithm, macros, os, strutils]
import ui

type
  Example* = object
    code*: seq[string]       ## its lines, without imports, ending with the view rather than let view =
    view*: proc (): View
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

proc exampleView(code: seq[string]): NimNode =
  ## proc (): View = <the example>, giving the view its last line is.
  newProc(params = [ident"View"], body = parseStmt(code.join("\n")), procType = nnkLambda)

macro primitiveDocs(dir: static string): untyped =
  ## The docs of every primitive in the folder, relative to this file.
  let base = parentDir(currentSourcePath()) / dir
  var files: seq[string]
  for kind, p in walkDir(base):  # walkDir, unlike fileExists, works when compiling to JavaScript
    if p.endsWith(".nim"): files.add p
  files.sort()
  var docs = nnkBracket.newTree()
  for f in files:
    let (doc, examples) = parse(staticRead(f))
    var exampleList = nnkBracket.newTree()
    for code in examples:
      exampleList.add nnkObjConstr.newTree(ident"Example", newColonExpr(ident"code", newLit(code)),
                                           newColonExpr(ident"view", exampleView(code)))
    docs.add nnkObjConstr.newTree(ident"PrimitiveDoc",
      newColonExpr(ident"name", newLit(f.extractFilename.changeFileExt(""))), newColonExpr(ident"doc", newLit(doc)),
      newColonExpr(ident"examples", prefix(exampleList, "@")))
  prefix(docs, "@")

let primitives* = primitiveDocs("../../packages/ui/src/ui/primitives")

proc path*(p: PrimitiveDoc): string = "/" & p.name

proc code(lines: seq[string]): View =
  ## Code, a line each, in the monospaced design, keeping its indentation.
  vstack(for line in lines:
           let indent = line.len - line.strip(trailing = false).len
           text(" ".repeat(indent) & line.strip(trailing = false))).fontDesign(monospaced)

proc view*(p: PrimitiveDoc): View =
  ## The primitive's page: its name and doc, then each example's code in monospace and the view it makes.
  vstack(
    text(p.name).font(title),
    text(p.doc),
    for e in p.examples:
      vstack(code(e.code), e.view()))

proc primitive*(name: string): PrimitiveDoc =
  for p in primitives:
    if p.name == name: return p
  raise newException(KeyError, "no primitive " & name)
