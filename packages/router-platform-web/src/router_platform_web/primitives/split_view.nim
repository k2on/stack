## splitView(sidebar, detail): the sidebar beside the page, which takes the room it's given, as SwiftUI's does. The
## sidebar is its rows' width and the page has the rest, centered in it like a window's view. With a toolbar on it,
## the toolbar's bar is over the page only, beside the sidebar's column, as in a Mac's title bar.
import ui, ui_platform_web

proc html*(source: string): Rule =
  ("splitView", Html(proc (view: View, render: Render): string =
    element("div", view, render(view.children[0]) & "<div class=\"detail\">" & render(view.children[1]) & "</div>",
            "splitView")))

proc css*(): ClassCss = @[
  ("$", @["display: flex", "align-self: stretch", "flex-grow: 1", "min-height: 0"]),
  ("$ > .detail", @["flex: 1", "min-width: 0", "display: flex", "flex-direction: column", "align-items: center",
                    "justify-content: center"]),
  ("$ > .detail > [class*='frame-winfinity']", @["width: 100%"]),
  ("$ > .detail > [class*='hinfinity']", @["flex-grow: 1", "align-self: stretch"]),
  # a toolbar on it: the sidebar a column of its own, the bar and the page beside it
  (".toolbar:has(> $)", @["display: grid", "grid-template-columns: auto 1fr", "grid-template-rows: auto 1fr"]),
  (".toolbar > $", @["display: contents"]),
  (".toolbar:has(> $) > .toolbarItems", @["grid-column: 2", "grid-row: 1", "padding-left: 0"]),
  (".toolbar > $ > :first-child", @["grid-column: 1", "grid-row: 2"]),
  (".toolbar > $ > .detail", @["grid-column: 2", "grid-row: 2"])]
