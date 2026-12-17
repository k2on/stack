## ui's primitives as the docs show them, read from their files: each one's doc comment and its runnableExamples,
## as code (the Nim, and the HTML and SwiftUI it becomes) and as `example(id)`, a component with each example as a
## branch, compiled in like any view, so
## it is drawn natively on every platform. An example ends with `let view = ...`, the view it shows. nim doc runs
## the same examples, so they stay working. app/[component].nim shows each on its page.
import std/[algorithm, macros, os, strutils]
import ui, ui_platform_web, ui_platform_apple

type
  Example* = object
    id*: string              ## its branch of example(id): the primitive's name and the example's number, text-0
    code*: seq[string]       ## its lines, without imports, with the view rather than let view =
    html*: seq[string]       ## the HTML it renders as
    swift*: seq[string]      ## the SwiftUI view it generates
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
      for line in code.mitems:  # the view, which may go on over the lines after
        if line.startsWith("let view = "): line = line["let view = ".len .. ^1]
      result.examples.add code
    else: inc i

macro examplesIn(dir: static string): untyped =
  ## For every primitive in the folder (relative to this file): a component for each of its examples, nameNExample;
  ## `let primitives*`, their docs, with each example's code as Nim, HTML and SwiftUI; and the example component.
  let base = parentDir(currentSourcePath()) / dir
  var files: seq[string]
  for kind, p in walkDir(base):  # walkDir, unlike fileExists, works when compiling to JavaScript
    if p.endsWith(".nim"): files.add p
  files.sort()
  result = newStmtList()
  var docs = nnkBracket.newTree()
  var branches = nnkCaseStmt.newTree(ident"id")
  for f in files:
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
        newColonExpr(ident"html", newCall(ident"codeLines", newCall(ident"pretty", newCall(ident"html",
          newCall(ident(component)))))),
        newColonExpr(ident"swift", newCall(ident"codeLines", newCall(ident"swiftView", ident(component & "Shape")))))
      branches.add nnkOfBranch.newTree(newLit(id), newCall(ident(component)))
    docs.add nnkObjConstr.newTree(ident"PrimitiveDoc",
      newColonExpr(ident"name", newLit(name)), newColonExpr(ident"doc", newLit(doc)),
      newColonExpr(ident"examples", prefix(exampleList, "@")))
  branches.add nnkElse.newTree(newCall(ident"text", newLit("")))
  result.add newLetStmt(postfix(ident"primitives", "*"), prefix(docs, "@"))
  # proc example*(id: string): View {.component.} = vstack(case id of "text-0": text0Example() ...), as a
  # component gives one view
  result.add newProc(postfix(ident"example", "*"), [ident"View", newIdentDefs(ident"id", ident"string")],
                     newStmtList(newCall(ident"vstack", branches)), pragmas = nnkPragma.newTree(ident"component"))

proc codeLines(code: string): seq[string] = code.strip.splitLines

examplesIn("../../packages/ui/src/ui/primitives")

proc codeLine*(line: string): string =
  ## A line of code with its indentation as non-breaking spaces, which HTML keeps, as it does an empty line as one.
  let indent = line.len - line.strip(trailing = false).len
  if line.strip == "": "\u00A0" else: "\u00A0".repeat(indent) & line.strip(trailing = false)

proc lines*(e: Example, language: string): seq[string] =
  ## The example's code in a language: nim, html or swift.
  case language
  of "html": e.html
  of "swift": e.swift
  else: e.code

proc path*(p: PrimitiveDoc): string = "/" & p.name

proc primitive*(name: string): PrimitiveDoc =
  for p in primitives:
    if p.name == name: return p
  raise newException(KeyError, "no primitive " & name)

type Picture* = tuple[device, name, source: string]
  ## A picture of an example as a platform draws it: the device's id and name, and the image's source.

const shotFiles = block:
  # the pictures CI took (see .github/workflows/apple.yml), device/file, in build/shots when the docs are built
  var files: seq[string]
  for _, device in walkDir(parentDir(currentSourcePath()) / ".." / ".." / "build" / "shots"):
    for _, f in walkDir(device):
      if f.endsWith(".png"): files.add device.extractFilename & "/" & f.extractFilename
  files.sort()
  files

const devices = [("mac", "Mac"), ("iphone", "iPhone"), ("ipad", "iPad")]

proc pictures*(id: string): seq[Picture] =
  ## The example as the other platform draws it: in the Apple app, the web's picture, on the docs' site; on the web,
  ## each Apple device's there is, which the docs build copies to the site's shots/.
  when defined(appleCore):
    @[("web", "the web", "shots/web/" & id & "@2x.png")]
  else:
    for (device, name) in devices:
      for f in shotFiles:
        if f.startsWith(device & "/" & id & "@"): result.add (device, name, "shots/" & f)

proc picture*(id, device: string): Picture =
  ## The device's picture of the example, or the first there is.
  let all = pictures(id)
  for p in all:
    if p.device == device: return p
  if all.len > 0: all[0] else: ("", "", "")
