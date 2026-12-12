# Package

version       = "0.1.0"
author        = "stack contributors"
description   = "A UI stack: views as data, file-based routes and a synced fact log"
srcDir        = "src"

# Dependencies

requires "nim >= 2.4.2"

# Tasks

task test, "Run the tests natively and on the JS backend":
  exec "nim r --hints:off tests/tstack.nim"
  exec "nim js -r --hints:off -d:nodejs tests/tstack.nim"

task docs, "Write the docs site to build/docs, with its app.js":
  exec "nim r --hints:off docs/main.nim"
  exec "nim js --hints:off -d:release -o:build/docs/app.js docs/main.nim"

task devtools, "Build the Stack Explorer extension's app.js":
  exec "nim js --hints:off -d:release -o:devtools/extension/app.js devtools/panel.nim"
