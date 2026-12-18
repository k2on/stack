# The app package, and its command line, app (src/app/cli.nim): `nimble install` puts it in ~/.nimble/bin.
version = "0.1.0"
author = "Stack"
description = "An app, made of a router, themes, platforms and screenshots, and its command line, app"
license = "MIT"
srcDir = "src"
installExt = @["nim"]
namedBin = {"app/cli": "app"}.toTable()

requires "nim >= 2.4.0"
