## splitView(sidebar, detail): the sidebar beside the page, which takes the room it's given, as SwiftUI's does. The
## sidebar is its rows' width and the page has the rest, centered in it like a window's view.
import ui, ui_platform_web

proc html*(source: string): Rule =
  ("splitView", Html(proc (view: View, render: Render): string =
    element("div", view, render(view.children[0]) & "<div class=\"detail\">" & render(view.children[1]) & "</div>",
            "splitView")))

proc css*(): Css = @[("", @["display: flex", "align-self: stretch", "flex-grow: 1", "min-height: 0"]),
                     (" > .detail", @["flex: 1", "min-width: 0", "display: flex", "flex-direction: column",
                                      "align-items: center", "justify-content: center"]),
                     (" > .detail > [class*='frame-winfinity']", @["width: 100%"]),
                     (" > .detail > [class*='hinfinity']", @["flex-grow: 1", "align-self: stretch"])]
