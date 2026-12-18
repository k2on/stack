## The docs site. Natively it writes the pages to build/docs, and with -d:apple the Apple app to build/apple;
## compiled with nim js it is the pages' app.js. Natively, `screenshot` takes the screenshots its pages mark on a
## platform's devices instead (see .github/workflows and the screenshot package).
##   nim r docs/src/main.nim
##   nim js -d:release -o:build/docs/app.js docs/src/main.nim
##   nim r docs/src/main.nim screenshot <platform> <folder> [--<option>:<value> ...]
import router, ui, platform_web, platform_apple
import routes, examples

const screenshotBranch {.strdefine.} = "https://raw.githubusercontent.com/k2on/stack/screenshots/"
  ## Where the Apple devices' screenshots are: a branch of their own, one commit, replaced by each run of the Apple
  ## workflow, which takes them once the site is up. -d:screenshotBranch=<URL> takes them from elsewhere, as a
  ## preview of screenshots not yet pushed.

# The platforms the docs show, in the Code picker's order, each with where its screenshots are: the web's on the
# site, taken by the Docs workflow as it builds it; Apple's on the screenshots branch.
docs([(web, "screenshots/"), (apple, screenshotBranch)], drawnOn = when defined(appleCore): apple else: web)

routePages("app")

when defined(js):
  import router_platform_web
  start(router())
elif defined(appleCore):
  import router_platform_apple
  exportApp(router())  # the Apple app's core (see writeApp)
else:
  import router_platform_web, screenshot
  when defined(apple): import router_platform_apple
  # `screenshot <platform> <folder>` takes the screenshots the pages mark, on each of the platform's devices
  if not screenshot(router(), platforms):
    writeSpa(router(), "build/docs", appLayout.themes, title = "Stack")
    when defined(apple):
      const docsSite {.strdefine.} = "https://k2on.github.io/stack/"
        ## The site, whose screenshots of the web the app shows: -d:docsSite=<URL> for another, as a preview
      writeApp(router(), "build/apple", appLayout.themes, title = "Stack", site = docsSite)
