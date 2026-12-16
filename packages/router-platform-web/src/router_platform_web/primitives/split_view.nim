## splitView(sidebar, detail): the sidebar beside the page, which takes the room it's given, as SwiftUI's does. The
## sidebar is its rows' width and the page has the rest, centered in it like a window's view. Its columns shown are
## the data's (router/sidebarVisibility), and a button over the sidebar's trailing end, as on a Mac, collapses it or
## shows it: ui's button, setting them, as ui_platform_web draws any. With
## a toolbar on it, the toolbar's bar is over the page only, beside the button, as in a Mac's title bar.
import data, ui, ui_platform_web, router

proc html*(source: string, db: Db): Rule =
  let hidden = columns(db) == "detailOnly"
  ("splitView", Html(proc (view: View, render: Render): string =
    # a button that sets the columns shown, as ui draws any, then the sidebar and the page
    let toggle = button(text("📑"), selection = toProp(sidebarVisibility), value = (if hidden: "all" else: "detailOnly"))
    element("div", view, render(toggle) & render(view.children[0]) & "<div class=\"detail\">" &
      render(view.children[1]) & "</div>", "splitView" & (if hidden: " detailOnly" else: ""))))

proc css*(): ClassCss = @[
  # the button above the sidebar, the page beside both
  ("$", @["display: grid", "grid-template-columns: auto 1fr", "grid-template-rows: auto 1fr", "align-self: stretch",
          "flex-grow: 1", "min-height: 0"]),
  ("$ > :first-child", @["grid-column: 1", "grid-row: 1", "justify-self: end", "align-self: center",
                           "margin: 0.5rem 1rem"]),
  ("$ > :nth-child(2)", @["grid-column: 1", "grid-row: 2"]),
  ("$.detailOnly > :nth-child(2)", @["display: none"]),
  ("$ > .detail", @["grid-column: 2", "grid-row: 1 / span 2", "min-width: 0", "display: flex",
                    "flex-direction: column", "align-items: center", "justify-content: center"]),
  ("$ > .detail > [class*='frame-winfinity']", @["width: 100%"]),
  ("$ > .detail > [class*='hinfinity']", @["flex-grow: 1", "align-self: stretch"]),
  # a toolbar on it: its bar beside the button, over the page
  (".toolbar:has(> $)", @["display: grid", "grid-template-columns: auto 1fr", "grid-template-rows: auto 1fr"]),
  (".toolbar > $", @["display: contents"]),
  (".toolbar:has(> $) > .toolbarItems", @["grid-column: 2", "grid-row: 1", "padding-left: 0"]),
  (".toolbar > $ > .detail", @["grid-row: 2"])]
