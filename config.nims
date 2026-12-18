# Tasks for the whole workspace, run from the repo root: nim docs, nim devtools.

task docs, "Write the docs site to build/web, with its app.js":
  exec "nim r --hints:off docs/src/main.nim build web"
  exec "nim js --hints:off -d:release -o:build/web/app.js docs/src/main.nim"

task apple, "Write the docs as a Swift package for any Apple platform, to build/apple (swift run there, on a Mac)":
  exec "nim r --hints:off docs/src/main.nim build apple"

task devtools, "Build the Stack Explorer extension's app.js":
  exec "nim js --hints:off -d:release -o:devtools/extension/app.js devtools/src/devtools.nim"

task examples, "Run ui's runnableExamples, which the docs show":
  for f in listFiles("packages/ui/src/ui/primitives"):
    if f[^4 .. ^1] == ".nim": exec "nim doc --hints:off --outdir:build/api " & f
