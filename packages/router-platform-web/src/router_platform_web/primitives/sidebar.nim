## sidebar(rows...): a <nav> of its rows, leading, with the link to the page shown in bold. A theme styles its
## parts (see ui's PartStyle): sidebar, its padding and width (its column's background and edges are the split
## view's); sidebar.row, each link, normal, selected (the page shown) and hovered; sidebar.row.accessory, a
## chevron at a row's end, shown in its color and width; list.group, the card a section's rows, or the rows
## before the first section, sit on, its background and the radius of its outer corners; list.separator, a line
## between rows, its background, height and leading inset.
import std/[sequtils, strutils]
import data, ui, ui_platform_web

proc html*(source: string, db: Db): Rule =
  ("sidebar", Html(proc (view: View, render: Render): string =
    element("nav", view, view.children.mapIt(render(it)).join(""), "sidebar")))

const chevron = "url(\"data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 8 14'%3E" &
  "%3Cpath d='M1.5 1.5l5 5.5-5 5.5' fill='none' stroke='black' stroke-width='2' stroke-linecap='round' " &
  "stroke-linejoin='round'/%3E%3C/svg%3E\") center / contain no-repeat"

const row = @[("background", "background", "var(" & styleVar("list.group", normal, "background") & ", none)"),
             ("color", "color", "var(--accent, LinkText)"),
             ("border-radius", "radius", "0"), ("padding", "padding", "0"), ("min-height", "height", "auto"),
             ("font-size", "size", "inherit")]

proc css*(): ClassCss = @[
  ("$", @["display: flex", "flex-direction: column", "align-items: flex-start", "box-sizing: border-box"] &
        styled("sidebar", normal, [("padding", "padding", "0 1rem"), ("min-width", "width", "auto")])),
  # each row the sidebar's width, so a row's background is
  ("$ a, $ .section", @["align-self: stretch"]),
  ("$ a", @["display: flex", "align-items: center", "box-sizing: border-box", "position: relative"] &
          styled("sidebar.row", normal, row & @[("font-weight", "weight", "inherit")])),
  ("$ a:hover", styled("sidebar.row", hovered, row & @[("font-weight", "weight", "inherit")])),
  ("$ [aria-current]", styled("sidebar.row", selected, row & @[("font-weight", "weight", "600")])),
  # a group's outer corners: its first row's top ones, its last row's bottom ones
  ("$ a:first-of-type", @["border-start-start-radius: var(" & styleVar("list.group", normal, "radius") &
                          ", var(" & styleVar("sidebar.row", normal, "radius") & ", 0))",
                          "border-start-end-radius: var(" & styleVar("list.group", normal, "radius") &
                          ", var(" & styleVar("sidebar.row", normal, "radius") & ", 0))"]),
  ("$ a:last-of-type", @["border-end-start-radius: var(" & styleVar("list.group", normal, "radius") &
                         ", var(" & styleVar("sidebar.row", normal, "radius") & ", 0))",
                         "border-end-end-radius: var(" & styleVar("list.group", normal, "radius") &
                         ", var(" & styleVar("sidebar.row", normal, "radius") & ", 0))"]),
  # the chevron, at the row's end, none without a width
  ("$ a::before", @["content: \"\"", "order: 1", "margin-inline-start: auto", "flex: none", "height: 0.75rem",
                    "mask: " & chevron, "-webkit-mask: " & chevron] &
                   styled("sidebar.row.accessory", normal, [("width", "width", "0"),
                     ("background", "color", "transparent")])),
  # the line under each row but a group's last, from its inset to the row's end
  # (a border, which a browser draws however thin, where it may drop a box under a pixel)
  ("$ a:not(:last-of-type)::after", @["content: \"\"", "position: absolute", "right: 0", "bottom: 0",
                                      "border-top-style: solid"] &
                                     styled("list.separator", normal, [("border-top-width", "height", "0"),
                                       ("border-top-color", "background", "transparent"),
                                       ("left", "padding-leading", "0")]))]
