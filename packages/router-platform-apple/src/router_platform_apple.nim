## The router in SwiftUI: how router's primitives are drawn, for ui_platform_apple. One file each in
## router_platform_apple/primitives, as in ui_platform_apple.
import data, ui, ui_platform_apple, router

importFolder("router_platform_apple/primitives")

let rules*: seq[SwiftRule] = eachFile("router_platform_apple/primitives", (kind, SwiftView(file.swift)))
  ## The router's primitives: swiftApp(..., rules = router_platform_apple.rules & ui_platform_apple.rules).

proc screen*(router: Router, db: Db): View =
  ## The page the data names, in the router's layout: the core's view model.
  for page in router.pages:
    if page.path == current(db): return router.show(page, db)
  text("No page at " & current(db))

template exportApp*(appRouter: Router) =
  ## Exports the core (see ui_platform_apple's exportCore) for the app: its view model is the screen.
  let theRouter = appRouter
  proc appScreen(db: Db): View = screen(theRouter, db)
  exportCore(appScreen)

when not defined(js):
  proc writePackage(router: Router, dir: string, theme: Themes, title, main: string) =
    var name = ""
    for c in title:
      if c in {'a'..'z', 'A'..'Z', '0'..'9'}: name.add c
    if name == "" or name[0] in {'0'..'9'}: name = "App" & name
    writePackage(dir, name, swiftNodeApp(theme, router_platform_apple.rules & ui_platform_apple.rules,
      ui_platform_apple.modifiers, primitiveProps(), modifierProps()), main)

  template writeApp*(router: Router, dir: string, theme: Themes = standard, title = "App") =
    ## The app as a Swift package for any Apple platform (see ui_platform_apple's writePackage). The file that
    ## calls it is the app's main: built with -d:appleCore, it calls exportApp.
    writePackage(router, dir, theme, title, instantiationInfo(fullPaths = true).filename)
