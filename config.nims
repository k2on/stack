# Tasks for the whole workspace, run from the repo root: nim docs, nim devtools.

task docs, "Write the docs site to build/docs, with its app.js":
  exec "nim r --hints:off docs/src/main.nim"
  exec "nim js --hints:off -d:release -o:build/docs/app.js docs/src/main.nim"

task devtools, "Build the Stack Explorer extension's app.js":
  exec "nim js --hints:off -d:release -o:devtools/extension/app.js devtools/src/devtools.nim"
