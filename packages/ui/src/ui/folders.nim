## Folders of parts, one file each, which a package finds without a list to keep: ui's primitives and modifiers,
## and how each platform draws them. A file's kind is its name in camelCase (font_design.nim is fontDesign).
##
##   importFolder("primitives")                          # imports every file in the folder
##   let rules = eachFile("primitives", (kind, file.html))  # one entry per file
##
## In eachFile's entry, `file` is the file's module, `kind` its kind, and `sibling(".swift")` the text of the file
## beside it with that extension, or "" if there is none.
import std/[algorithm, macros, os, strutils]

proc kindOf(stem: string): string =
  for i, part in pairs(stem.split('_')):
    result.add(if i == 0: part else: part[0].toUpperAscii & part[1 .. ^1])

proc files(dir: NimNode): seq[string] =
  ## The folder's .nim files, without the extension, relative to the module that names it.
  if dir.kind notin {nnkStrLit, nnkRStrLit, nnkTripleStrLit}: error("expected a folder as a string literal", dir)
  let base = parentDir(dir.lineInfoObj.filename) / dir.strVal
  for kind, p in walkDir(base):
    if kind in {pcFile, pcLinkToFile} and p.endsWith(".nim"): result.add p.changeFileExt("")
  result.sort()
  if result.len == 0: error("no files in " & base, dir)

proc alias(path: string): NimNode =
  ident(path.extractFilename & "_" & path.parentDir.extractFilename)

macro importFolder*(dir: untyped, exported: static bool = false): untyped =
  ## Imports every file in the folder, and with exported, exports them too.
  result = newStmtList()
  for path in files(dir):
    result.add nnkImportStmt.newTree(nnkInfix.newTree(ident"as", newLit(path), alias(path)))
    if exported: result.add nnkExportStmt.newTree(alias(path))

proc fill(n: NimNode, path: string): NimNode =
  ## The entry for one file: file, kind and sibling(ext) filled in.
  if n.kind == nnkIdent and n.eqIdent("file"): return alias(path)
  if n.kind == nnkIdent and n.eqIdent("kind"): return newLit(kindOf(path.extractFilename))
  if n.kind == nnkCall and n[0].eqIdent("sibling") and n.len == 2 and n[1].kind == nnkStrLit:
    let other = path & n[1].strVal
    for _, p in walkDir(parentDir(path)):  # walkDir, unlike fileExists, works when compiling to JavaScript
      if p == other: return newLit(staticRead(other))
    return newLit("")
  result = copyNimNode(n)
  for c in n: result.add fill(c, path)

macro eachFile*(dir: untyped, entry: untyped): untyped =
  ## @[entry for each file in the folder], which importFolder has imported.
  var entries = nnkBracket.newTree()
  for path in files(dir): entries.add fill(entry, path)
  prefix(entries, "@")
