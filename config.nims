# Tasks for the whole workspace, run from the repo root: nim test, nim docs, nim devtools.
import std/[os, strutils]

task test, "Run every crate's tests, natively and on the JS backend":
  for crate in listDirs("crates"):
    if dirExists(crate / "tests"):
      for file in listFiles(crate / "tests"):
        if file.endsWith(".nim"):
          exec "nim r --hints:off " & file
          exec "nim js -r --hints:off -d:nodejs " & file

task docs, "Write the docs site to build/docs, with its app.js":
  exec "nim r --hints:off docs/src/main.nim"
  exec "nim js --hints:off -d:release -o:build/docs/app.js docs/src/main.nim"

task devtools, "Build the Stack Explorer extension's app.js":
  exec "nim js --hints:off -d:release -o:devtools/extension/app.js devtools/src/devtools.nim"
