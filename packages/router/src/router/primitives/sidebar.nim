## A splitView's sidebar: a list of rows, usually links, with the row whose page is shown selected. SwiftUI's List
## in the sidebar style, its selection the path shown (router/location).
import ui

primitive sidebar(rows: varargs[View])

runnableExamples:
  import ui, router
  let view = splitView(
    sidebar(
      link("/", text("Overview")),
      section("Primitives",
        link("/picker", text("picker")),
        link("/toggle", text("toggle")))),
    text("The page"))
