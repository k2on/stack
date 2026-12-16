## The router in SwiftUI: the app's shell (see router_platform_apple/package) and its core, whose view model is the
## page shown. Its link is a button, which ui_platform_apple draws.
import data, ui, ui_platform_apple, router
import router_platform_apple/package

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

proc writePackage(router: Router, dir: string, theme: Themes, title, main: string) =
  var name = ""
  for c in title:
    if c in {'a'..'z', 'A'..'Z', '0'..'9'}: name.add c
  if name == "" or name[0] in {'0'..'9'}: name = "App" & name
  writePackage(dir, name, swiftNodeApp(theme, ui_platform_apple.rules,
    ui_platform_apple.modifiers, primitiveProps(), modifierProps()), main)

template writeApp*(router: Router, dir: string, theme: Themes = standard, title = "App") =
  ## The app as a Swift package for any Apple platform (see router_platform_apple/package). The file that
  ## calls it is the app's main: built with -d:appleCore, it calls exportApp.
  writePackage(router, dir, theme, title, instantiationInfo(fullPaths = true).filename)
