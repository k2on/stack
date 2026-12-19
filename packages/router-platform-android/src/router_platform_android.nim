## The router in Jetpack Compose: the app's shell (see router_platform_android/package) and its core, whose view
## model is the screen: the layout's model and the page's, which generated Compose shows. The path is the router's,
## as on the web: router/location in the data, which links set.
import std/sequtils
import data, ui, ui_platform_android, router
when not defined(js):
  import router_platform_android/package  # writes files: the rules alone are drawn in JavaScript, as code to show

# how the router's views are drawn, a file each as in router, with the Kotlin each needs beside it
importFolder("router_platform_android/primitives")

let rules*: seq[KotlinRule] = ui_platform_android.rules & eachFile("router_platform_android/primitives",
    when compiles(file.kotlin):
      @[(kind, KotlinView(file.kotlin), when compiles(file.takes): file.takes else: newSeq[string](),
         when compiles(file.gives): file.gives else: newSeq[(string, string)]())]
    else: newSeq[KotlinRule]()).concat &
  @[("component:link", KotlinView(sidebar_primitives.row), newSeq[string](), newSeq[(string, string)]())]
  ## How ui's primitives and the router's are drawn, and a link in a sidebar.

const routerSupport = eachFile("router_platform_android/primitives", (kind, sibling(".kt"))).filterIt(it[1] != "")
  ## The Kotlin the router's views use, a file each.

template exportApp*(appRouter: Router) =
  ## Exports the core (see ui_platform_android's exportCore) for the app: its view model is the screen, as the router
  ## encodes it.
  let theRouter = appRouter
  proc appScreen(db: Db): Encoded = Encoded(theRouter.encodedScreen(db))
  exportCore(appScreen)

when not defined(js):
  proc writeProject(router: Router, dir, bundle, title, site, main: string) =
    var name = ""
    for c in title:
      if c in {'a'..'z', 'A'..'Z', '0'..'9'}: name.add c
    if name == "" or name[0] in {'0'..'9'}: name = "App" & name
    writeProject(dir, name, bundle, composeApp(router.shapes, router.pageTypes, router.layout.typeName, rules,
      ui_platform_android.modifiers, site), support & routerSupport, main)

  template writeApp*(router: Router, dir: string, bundle: string, title = "App", site = "", main = "") =
    ## The app as a Gradle project (see router_platform_android/package). main is the app's main file, by default
    ## the one that calls it: built with -d:stackApp=android, it calls exportApp. bundle is its application id. site is
    ## the URL of the app's site, if it has one, which relative URLs are on, as an image's source.
    writeProject(router, dir, bundle, title, site,
                 if main != "": main else: instantiationInfo(fullPaths = true).filename)
