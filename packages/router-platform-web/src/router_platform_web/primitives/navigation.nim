## The router's views on the web. A link (a button that sets the path shown) is an <a> to the page's file,
## relative to the page it is on, so the site works from any folder, without JavaScript too; the one to the page
## shown is aria-current. Other buttons are drawn as ui_platform_web draws them. A splitView is a sidebar column
## beside the page, and a sidebar a <nav> of its rows.
import std/[sequtils, strutils]
import ui, ui_platform_web, router
import ../paths

proc navigation*(source: string): seq[Rule] =
  ## The rules for the router's views on the page at source.
  var button: Html
  for r in rules:
    if r.kind == "button": button = r.html
  result.add ("button", Html(proc (view: View, render: Render): string =
    if view.prop("selection") != toProp(location): return button(view, render)
    let current = if view.prop("value") == source: " aria-current=\"page\"" else: ""
    "<a href=\"" & up(source) & file(view.prop("value")) & "\"" & attributes(view) & current & ">" &
      render(view.children[0]) & "</a>"))
  result.add ("splitView", Html(proc (view: View, render: Render): string =
    element("div", view, render(view.children[0]) & "<div class=\"detail\">" & render(view.children[1]) & "</div>",
            "splitView")))
  result.add ("sidebar", Html(proc (view: View, render: Render): string =
    element("nav", view, view.children.mapIt(render(it)).join(""), "sidebar")))

# A splitView takes the room it's given, as SwiftUI's does, with the sidebar its rows' width and the page the
# rest, centered in it like a window's view. A sidebar's rows are leading, and the one shown is bold.
const navigationStylesheet* =
  rule(".splitView", ["display: flex", "align-self: stretch", "flex-grow: 1", "min-height: 0"]) &
  rule(".splitView > .detail", ["flex: 1", "min-width: 0", "display: flex", "flex-direction: column",
                                "align-items: center", "justify-content: center"]) &
  rule(".splitView > .detail > [class*='frame-winfinity']", ["width: 100%"]) &
  rule(".splitView > .detail > [class*='hinfinity']", ["flex-grow: 1", "align-self: stretch"]) &
  rule(".sidebar", ["display: flex", "flex-direction: column", "align-items: flex-start", "padding: 0 1rem"]) &
  rule(".sidebar [aria-current]", ["font-weight: 600"])
