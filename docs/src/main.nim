## The docs: the site, on the web and as an Apple app, and the screenshots of their examples. Built with the app
## command (packages/app: nimble install there, or nim c packages/app/src/app/cli.nim), from the repo:
##   app build web          the pages, into build/web, with app.js
##   app build apple        the Swift package, into build/apple
##   app screenshot <platform> <folder> [--<option>:<value> ...]
from std/options import some
from ui import Theme, themes, FontDesign
from router import routePages
from app import app, with
from platform_web import web, spa
from platform_apple import apple
from screenshot import screenshots

routePages("app")

const mono = Theme(name: "mono", design: some(monospaced))

app("Stack").with(
  router(),
  themes(mono),
  web(site = "https://k2on.github.io/stack/", kind = spa),
  apple(bundle = "dev.stack.docs"),
  screenshots())
