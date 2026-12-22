## A sidebar beside the page: SwiftUI's NavigationSplitView on Apple platforms, a column beside the page on the
## web. The detail is placed as a window places its view, centered: frame it to put it elsewhere.
##
## Its columns are its own state, in the app's data beside the path, which the router knows nothing of: whether the
## sidebar is collapsed, and where there's room for one column, as on a phone, whether its back button has shown
## the list over the page.
import data, ui
import ../schema

primitive splitView(sidebar: View, detail: View)

schema "router":
  sidebarVisibility: string  ## its columns shown: all, or detailOnly with its sidebar collapsed
  compactColumn: string      ## sidebar once its back button shows the list, where it has room for one column

proc columns*(db: Db): string = db.latest(sidebarVisibility, "all")
  ## Its columns shown: all, or detailOnly with the sidebar collapsed.

proc compact*(db: Db): string =
  ## The column it shows where it has room for one: sidebar, the list, from when its back button shows it until
  ## the app goes to a path, which pushes the page over it again; else detail, the page.
  if db.latest(compactColumn, "detail") == "sidebar" and db.newest(compactColumn) > db.newest(location): "sidebar"
  else: "detail"

runnableExamples:
  import ui, router
  let view = splitView(
    sidebar(link("/", text("Overview"))),
    text("The page"))
