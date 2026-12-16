## sidebar(rows...): a <nav> of its rows, leading, with the link to the page shown in bold.
import std/[sequtils, strutils]
import data, ui, ui_platform_web

proc html*(source: string, db: Db): Rule =
  ("sidebar", Html(proc (view: View, render: Render): string =
    element("nav", view, view.children.mapIt(render(it)).join(""), "sidebar")))

proc css*(): ClassCss = @[
  ("$", @["display: flex", "flex-direction: column", "align-items: flex-start", "padding: 0 1rem"]),
  ("$ [aria-current]", @["font-weight: 600"])]
