## A link to a path, or to a route: link(Route.text, text("Text")). A borderless button, in the accent color, that
## sets the path shown. A component, with its child a slot, so pages and the layout can show it (routeEnum gives
## the Route overloads); each router platform draws its button as a link of its own.
import ui
import data
import ../schema

proc link*(to: string, child: View): View {.component.} =
  button(child, selection = "router/location", value = to).buttonStyle(borderless).foregroundStyle(accent)

static: doAssert toProp(location) == "router/location"

runnableExamples:
  import ui, router
  let view = link("/picker", text("picker"))
