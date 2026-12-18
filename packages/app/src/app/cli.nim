## app: an app's command line, from its project's folder. The app is its own command line natively (see app), so
## this finds its main file and runs it with Nim, with the words given:
##
##   app build web                     nim r <main> build web
##   app build apple
##   app screenshot apple screenshots --bundle:dev.example.ci
##   app -d:name=value build apple     a define, -d:..., goes to Nim, before the main file
##
## The main file is --main:<file>, or the only one there is of src/main.nim and <folder>/src/main.nim. Installed
## with nimble (packages/app/app.nimble), it is ~/.nimble/bin/app, and changes as the package does.
import std/[os, osproc, strutils]

proc mainFile(given: string): string =
  ## The app's main file: given, or the only src/main.nim, here or a folder down.
  if given != "": return given
  var found: seq[string]
  if fileExists("src" / "main.nim"): found.add "src" / "main.nim"
  for kind, folder in walkDir("."):
    if kind == pcDir and fileExists(folder / "src" / "main.nim"): found.add folder / "src" / "main.nim"
  if found.len == 1: return found[0].relativePath(getCurrentDir())
  if found.len == 0: quit "app: no src/main.nim here or a folder down; give one: --main:<file>"
  quit "app: more than one main file (" & found.join(", ") & "); give one: --main:<file>"

when isMainModule:
  var main = ""
  var defines, words: seq[string]
  for arg in commandLineParams():
    if arg.startsWith("--main:"): main = arg["--main:".len .. ^1]
    elif arg.startsWith("-d:") or arg.startsWith("--define:"): defines.add arg
    else: words.add arg
  quit execCmd(quoteShellCommand(@["nim", "r", "--hints:off"] & defines & @[mainFile(main)] & words))
