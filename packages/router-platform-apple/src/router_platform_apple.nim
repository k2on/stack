## The router in SwiftUI: the app's shell (see router_platform_apple/package) and its core, whose view model is the
## screen: the layout's model and the page's, which generated SwiftUI shows. The path is the router's, as on the
## web: router/location in the data, which links set.
import std/[sequtils, strutils]
import data, ui, ui_platform_apple, router
import router_platform_apple/package

proc splitViewSwift(props: Props, children: seq[string]): string =
  "NavigationSplitView {\n" & children[0].indent(4) & "\n} detail: {\n" & children[1].indent(4) & "\n}"

proc sidebarSwift(props: Props, children: seq[string]): string =
  "List(selection: core.route) {\n" & children.mapIt(it.indent(4)).join("\n") & "\n}\n.listStyle(.sidebar)"

let rules*: seq[SwiftRule] = ui_platform_apple.rules & @[("splitView", swiftView(splitViewSwift)),
                                                         ("sidebar", swiftView(sidebarSwift))]
  ## How ui's primitives and the router's are drawn.

const routeSupport = """
extension Core {
    /// The path shown, as a list's selection: a sidebar's. Choosing a row sends the core the message that shows
    /// its page, as its link does.
    var route: Binding<String?> {
        Binding(get: { self.model.path }, set: { if let path = $0 { self.update(.set(""" & "\"" & toProp(location) & "\"" & """, path)) } })
    }
}
"""

template exportApp*(appRouter: Router) =
  ## Exports the core (see ui_platform_apple's exportCore) for the app: its view model is the screen, as the router
  ## encodes it.
  let theRouter = appRouter
  proc appScreen(db: Db): Encoded = Encoded(theRouter.screen(db))
  exportCore(appScreen)

proc writePackage(router: Router, dir: string, theme: Themes, title, main: string) =
  var name = ""
  for c in title:
    if c in {'a'..'z', 'A'..'Z', '0'..'9'}: name.add c
  if name == "" or name[0] in {'0'..'9'}: name = "App" & name
  writePackage(dir, name, swiftApp(router.shapes, router.pageTypes, router.hasLayout, theme,
    rules, ui_platform_apple.modifiers, [support, routeSupport]), main)

template writeApp*(router: Router, dir: string, theme: Themes = standard, title = "App") =
  ## The app as a Swift package for any Apple platform (see router_platform_apple/package). The file that
  ## calls it is the app's main: built with -d:appleCore, it calls exportApp.
  writePackage(router, dir, theme, title, instantiationInfo(fullPaths = true).filename)
