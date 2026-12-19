## The docs: the site, on the web, as an Apple and an Android app and in a terminal, and the screenshots of their
## examples. Built with the app command (packages/app: nimble install there, or nim c packages/app/src/app/cli.nim),
## from the repo:
##   app build web          the pages, into build/web, with app.js
##   app build apple        the Swift package, into build/apple
##   app build android      the Gradle project, into build/android
##   app build terminal     the program for a terminal, into build/terminal, and its page, into build/web/terminal
##   app screenshot <platform> <folder> [--<option>:<value> ...]
from ui import Theme, themes
from theme_standard import standard, mono
from router import routePages
from app import app, with
from platform_web import web, spa
from platform_apple import apple
from platform_android import android
from platform_terminal import terminal
from screenshot import screenshots

routePages("app")

const unstyled = Theme()  # the platform's own font and colors, and on the web the browser's

app("Stack").with(
  router(),
  themes(mono, unstyled, default = standard),
  web(site = "https://k2on.github.io/stack/", kind = spa),
  apple(bundle = "dev.stack.docs"),
  android(bundle = "dev.stack.docs"),
  terminal(web = "build/web/terminal"),
  screenshots())
