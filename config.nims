# Tasks for the whole workspace, run from the repo root: nim devtools, nim examples. The docs are an app, built
# with the app command (packages/app): app build web, app build apple.

task devtools, "Build the Stack Explorer extension's app.js":
  exec "nim js --hints:off -d:release -o:devtools/extension/app.js devtools/src/devtools.nim"

task examples, "Run ui's runnableExamples, which the docs show, view's (props' types) and data's":
  for dir in ["packages/ui/src/ui/primitives", "packages/data/src/data"]:
    for f in listFiles(dir):
      if f[^4 .. ^1] == ".nim": exec "nim doc --hints:off --outdir:build/api " & f
  exec "nim doc --hints:off --outdir:build/api packages/ui/src/ui/view.nim"
