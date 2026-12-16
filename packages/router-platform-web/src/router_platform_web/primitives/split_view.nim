## splitView(sidebar, detail): the sidebar beside the page, which takes the room it's given, as SwiftUI's does. The
## sidebar is its rows' width and the page has the rest, centered in it like a window's view. Its columns shown are
## the data's (router/sidebarVisibility), and a button above the sidebar, as on a Mac, collapses it or shows it. With
## a toolbar on it, the toolbar's bar is over the page only, beside the button, as in a Mac's title bar.
import data, ui, ui_platform_web, router

const icon = "<svg width=\"18\" height=\"14\" viewBox=\"0 0 18 14\" fill=\"none\" stroke=\"currentColor\" " &
  "stroke-width=\"1.4\" aria-hidden=\"true\"><rect x=\"0.7\" y=\"0.7\" width=\"16.6\" height=\"12.6\" rx=\"2.5\"/>" &
  "<line x1=\"6\" y1=\"0.7\" x2=\"6\" y2=\"13.3\"/></svg>"
  ## The sidebar button's icon, as SF Symbols' sidebar.left.

proc html*(source: string, db: Db): Rule =
  let hidden = columns(db) == "detailOnly"
  ("splitView", Html(proc (view: View, render: Render): string =
    # a button that sets the columns, as any does (see ui_platform_web's button), then the sidebar and the page
    let toggle = "<button class=\"sidebarToggle\" data-selection=\"" & toProp(sidebarVisibility) &
      "\" data-value=\"" & (if hidden: "all" else: "detailOnly") & "\" aria-label=\"" &
      (if hidden: "Show sidebar" else: "Hide sidebar") & "\" aria-expanded=\"" & $(not hidden) & "\">" & icon &
      "</button>"
    element("div", view, toggle & render(view.children[0]) & "<div class=\"detail\">" & render(view.children[1]) &
      "</div>", "splitView" & (if hidden: " detailOnly" else: ""))))

proc css*(): ClassCss = @[
  # the button above the sidebar, the page beside both
  ("$", @["display: grid", "grid-template-columns: auto 1fr", "grid-template-rows: auto 1fr", "align-self: stretch",
          "flex-grow: 1", "min-height: 0"]),
  ("$ > .sidebarToggle", @["all: unset", "grid-column: 1", "grid-row: 1", "justify-self: start", "cursor: pointer",
                           "display: flex", "padding: 0.5rem 1rem", "color: var(--secondary, GrayText)"]),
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
