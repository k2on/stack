## The docs: the site, on the web, as an Apple and an Android app and in a terminal, and the screenshots of their
## examples. Built with the app command (packages/app: nimble install there, or nim c packages/app/src/app/cli.nim),
## from the repo:
##   app build web          the pages, into build/web, with app.js
##   app build apple        the Swift package, into build/apple
##   app build android      the Gradle project, into build/android
##   app build terminal     the program for a terminal, into build/terminal, and its page, into build/web/terminal
##   app screenshot <platform> <folder> [--<option>:<value> ...]
import std/sequtils
from data import Db
from ui import Theme, View, themes
from theme_standard import standard, mono
from router import Page, page, layout, router
from app import app, with
from platform_web import web, spa
from platform_apple import apple
from platform_android import android
from platform_terminal import terminal
from screenshot import screenshots
import ./examples
import ./app/[index, primitive_page, window_page]
import ./app/layout as docsLayout

# The pages: the overview, a page for each primitive, and one for each example that is a window's whole view. Each
# made by a proc of its own, so each page's closure has its own name.

proc primitiveRoute(name: string): Page =
  page("/" & name, proc (db: Db): PrimitivePageModel = primitivePageModel(db, name), primitive_page.primitivePage,
       primitivePageShape.typeName)

proc windowRoute(path: string): Page =
  page("/" & path, proc (db: Db): WindowPageModel = windowPageModel(path), window_page.windowPage, windowPageShape.typeName)

let pages = @[page("/", proc (db: Db): IndexModel = IndexModel(), proc (m: IndexModel): View = index(),
                  indexShape.typeName)] &
            primitives.mapIt(primitiveRoute(it.name)) & windowPaths().mapIt(windowRoute(it))

const unstyled = Theme()  # the platform's own font and colors, and on the web the browser's

app("Stack").with(
  router(pages, layout(layoutModel, docsLayout.layout, layoutShape.typeName)),
  themes(mono, unstyled, default = standard),
  web(site = "https://k2on.github.io/stack/", kind = spa),
  apple(bundle = "dev.stack.docs"),
  android(bundle = "dev.stack.docs"),
  terminal(web = "build/web/terminal"),
  screenshots())
