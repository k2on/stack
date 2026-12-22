## A build as a value: the files it makes, each by its path from the project's folder, before any is written. A
## platform's build (the web's pages, Apple's Swift package, Android's Gradle project, the terminal's program) is a
## function to a Build, and the app's command line writes one, lists it or checks it against what is on disk (see
## app's build), so that is written once for all of them.
##
##   @[text("build/web/index.html", page), copy("build/terminal/web/xterm.js", xtermJs),
##     made("build/web/app.js", "nim js src/main.nim", proc (path: string) = ...)]
import std/[sequtils, strutils]

type
  OutputKind* = enum
    text   ## a file whose contents the build has: a page, a Swift file
    made   ## a file, or a folder's files, a command makes as it is written: app.js from nim js, the core as C
  Output* = object
    path*: string                  ## from the project's folder: build/web/index.html
    case kind*: OutputKind
    of text:
      content*: string
    of made:
      how*: string                 ## what makes it, as a person would run it: nim js src/main.nim
      make*: proc (path: string)   ## makes it at path
  Build* = object
    outputs*: seq[Output]
    owns*: seq[string]             ## folders holding only what the build makes there: emptied before it writes, so
                                   ## a file it no longer makes goes

proc text*(path, content: string): Output = Output(path: path, kind: text, content: content)
proc made*(path, how: string, make: proc (path: string)): Output = Output(path: path, kind: made, how: how, make: make)

proc build*(outputs: openArray[Output], owns: openArray[string] = []): Build =
  Build(outputs: @outputs, owns: @owns)

proc `&`*(a, b: Build): Build = Build(outputs: a.outputs & b.outputs, owns: a.owns & b.owns)

proc paths*(b: Build): seq[string] = b.outputs.mapIt(it.path)

proc `$`*(o: Output): string =
  ## The output as a line of a listing: its path, and for one a command makes, the command.
  case o.kind
  of text: o.path
  of made: o.path & "  (" & o.how & ")"

when not defined(js):
  import std/os

  proc write*(b: Build) =
    ## Writes the build: empties the folders it owns, then makes each output, in order.
    for dir in b.owns: removeDir(dir)
    for o in b.outputs:
      case o.kind
      of text:
        createDir(parentDir(o.path))
        writeFile(o.path, o.content)
      of made:
        if parentDir(o.path) != "": createDir(parentDir(o.path))
        o.make(o.path)

  proc changed*(b: Build): seq[string] =
    ## The paths of the files it has whose contents differ from what is on disk, or that aren't there. What a
    ## command makes can't be compared without making it, so isn't.
    for o in b.outputs:
      if o.kind == text and (not fileExists(o.path) or readFile(o.path) != o.content): result.add o.path

  proc run*(command: openArray[string]) =
    ## Runs a command, as a made output does; a failure stops the build.
    let line = quoteShellCommand(command)
    if execShellCmd(line) != 0: raise newException(OSError, "failed: " & line)

  proc nimCommand*(backend, main: string, flags: openArray[string], output: string): seq[string] =
    ## The Nim compiler this was built with, compiling main with the backend (c, js) and the flags, to output.
    @[getCurrentCompilerExe(), backend, "--hints:off"] & @flags & @["-o:" & output, main]

  proc nimCore*(path, main: string, flags: openArray[string], nimbase = ""): Output =
    ## The app's main compiled to C, as a native shell's core: its C files, named so any C compiler takes them, in
    ## the folder at path, and nimbase.h, there or at nimbase. flags say the target (-d:stackApp=apple --os:macosx --cpu:arm64); any in
    ## STACK_CORE_FLAGS, split at spaces, come after, as -d:screenshotBranch=http://localhost:8792/ for a preview.
    let command = @[getCurrentCompilerExe(), "c", "--compileOnly", "--hints:off", "--app:staticlib", "--noMain",
                    "-d:release"] & @flags
    made(path, quoteShellCommand(command & @[main]), proc (path: string) =
      let cache = parentDir(path) / ".nimcache"
      removeDir(cache)
      run(command & @["--nimcache:" & cache] & getEnv("STACK_CORE_FLAGS").splitWhitespace & @[main])
      createDir(path)
      for f in walkFiles(cache / "*.c"): copyFile(f, path / f.extractFilename.replace("@", "_"))
      copyFile(getCurrentCompilerExe().parentDir.parentDir / "lib" / "nimbase.h",
               if nimbase == "": path / "nimbase.h" else: nimbase)
      removeDir(cache))
