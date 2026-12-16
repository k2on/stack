## A link to a path, or to a route: link(Route.text, text("Text")). A button that sets the path shown. A component,
## with its child a slot, so pages and the layout can show it (routeEnum gives the Route overloads); each router
## platform draws its button as a link of its own, and how it looks is the platform's and where it is: in a sidebar,
## a row of the list, in the text's color, as SwiftUI's.
import ui
import data
import ../schema

proc link*(to: string, child: View): View {.component.} =
  button(child, selection = "router/location", value = to)

static: doAssert toProp(location) == "router/location"
