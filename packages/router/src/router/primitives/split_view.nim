## A sidebar beside the page: SwiftUI's NavigationSplitView on Apple platforms, a column beside the page on the
## web. The detail is placed as a window places its view, centered: frame it to put it elsewhere.
import ui

primitive splitView(sidebar: View, detail: View)

runnableExamples:
  import ui, router
  let view = splitView(
    sidebar(link("/", text("Overview"))),
    text("The page"))
