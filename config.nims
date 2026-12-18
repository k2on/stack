# Tasks for the whole workspace, run from the repo root: nim devtools, nim examples. The docs are an app, built
# with the app command (packages/app): app build web, app build apple.

task devtools, "Build the Stack Explorer extension's app.js":
  exec "nim js --hints:off -d:release -o:devtools/extension/app.js devtools/src/devtools.nim"

task examples, "Run ui's runnableExamples, which the docs show":
  for f in listFiles("packages/ui/src/ui/primitives"):
    if f[^4 .. ^1] == ".nim": exec "nim doc --hints:off --outdir:build/api " & f
