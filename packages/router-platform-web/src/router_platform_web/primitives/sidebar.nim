## sidebar(rows...): a <nav> of its rows, leading, with the link to the page shown in bold. A theme styles its
## parts (see ui's PartStyle): sidebar, its padding and width (its column's background and edges are the split
## view's);
## sidebar.row, each link, normal, selected (the page shown) and hovered.
import std/[sequtils, strutils]
import data, ui, ui_platform_web

proc html*(source: string, db: Db): Rule =
  ("sidebar", Html(proc (view: View, render: Render): string =
    element("nav", view, view.children.mapIt(render(it)).join(""), "sidebar")))

const row = @[("background", "background", "none"), ("color", "color", "var(--accent, LinkText)"),
             ("border-radius", "radius", "0"), ("padding", "padding", "0"), ("min-height", "height", "auto"),
             ("font-size", "size", "inherit")]

proc css*(): ClassCss = @[
  ("$", @["display: flex", "flex-direction: column", "align-items: flex-start", "box-sizing: border-box"] &
        styled("sidebar", normal, [("padding", "padding", "0 1rem"), ("min-width", "width", "auto")])),
  # each row the sidebar's width, so a row's background is
  ("$ a, $ .section", @["align-self: stretch"]),
  ("$ a", @["display: flex", "align-items: center", "box-sizing: border-box"] &
          styled("sidebar.row", normal, row & @[("font-weight", "weight", "inherit")])),
  ("$ a:hover", styled("sidebar.row", hovered, row & @[("font-weight", "weight", "inherit")])),
  ("$ [aria-current]", styled("sidebar.row", selected, row & @[("font-weight", "weight", "600")]))]
