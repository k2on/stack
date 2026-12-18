## The docs: the site, on the web and as an Apple app, and the screenshots of their examples. Natively, the app's
## command line (see the app package):
##   nim r docs/src/main.nim build web          the pages, into build/web (and app.js: nim js, from this file)
##   nim r docs/src/main.nim build apple        the Swift package, into build/apple
##   nim r docs/src/main.nim screenshot <platform> <folder> [--<option>:<value> ...]
import app, platform_web, platform_apple, screenshot
import routes

routePages("app")

app("Stack").with(
  router(),
  web(site = "https://k2on.github.io/stack/", kind = spa),
  apple(),
  screenshots())
