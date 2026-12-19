## The router in SwiftUI: the app's shell (see router_platform_apple/package) and its core, whose view model is the
## screen: the layout's model and the page's, which generated SwiftUI shows. The path is the router's, as on the
## web: router/location in the data, which links set.
import std/[sequtils, strutils]
import data, ui, ui_platform_apple, router
when not defined(js):
  import router_platform_apple/package  # writes files: the rules alone are drawn in JavaScript, as code to show

# how the router's views are drawn, a file each as in router, with the Swift each needs beside it
importFolder("router_platform_apple/primitives")

let rules*: seq[SwiftRule] = ui_platform_apple.rules & eachFile("router_platform_apple/primitives",
    when compiles(file.swift): @[(kind, swiftView(file.swift))] else: newSeq[SwiftRule]()).concat
  ## How ui's primitives and the router's are drawn.

const routerSupport = eachFile("router_platform_apple/primitives", sibling(".swift")).filterIt(it != "").join("\n")
  ## The Swift the router's views use.

template exportApp*(appRouter: Router) =
  ## Exports the core (see ui_platform_apple's exportCore) for the app: its view model is the screen, as the router
  ## encodes it.
  let theRouter = appRouter
  proc appScreen(db: Db): Encoded = Encoded(theRouter.encodedScreen(db))
  exportCore(appScreen)

when not defined(js):
  proc writePackage(router: Router, dir: string, theme: Themes, title, site, main: string) =
    var name = ""
    for c in title:
      if c in {'a'..'z', 'A'..'Z', '0'..'9'}: name.add c
    if name == "" or name[0] in {'0'..'9'}: name = "App" & name
    writePackage(dir, name, swiftApp(router.shapes, router.pageTypes, router.layout.typeName, theme,
      rules, ui_platform_apple.modifiers, [support, routerSupport,
      "/// The app's site, which relative URLs, as an image's source, are on: as on the web, where a page's are its site's.\n" &
      "let appSite: URL? = " & (if site == "": "nil" else: "URL(string: " & swiftString(site) & ")") & "\n"]), main)

  template writeApp*(router: Router, dir: string, theme = Themes(), title = "App", site = "", main = "") =
    ## The app as a Swift package for any Apple platform (see router_platform_apple/package). main is the app's
    ## main file, by default the one that calls it: built with -d:stackApp=apple, it calls exportApp. site is the URL of
    ## the app's site, if it has one, which relative URLs are on, as an image's source.
    writePackage(router, dir, theme, title, site,
                 if main != "": main else: instantiationInfo(fullPaths = true).filename)
