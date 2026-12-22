## section(header, content): a <section> of its views, a column, under a small header in the quieter color, which
## a theme styles (section.header, see ui's PartStyle).
import std/[sequtils, strutils]
import ui
import ../common

proc html*(view: View, render: Render): string =
  element("section", view, "<h3 class=\"sectionHeader\">" & escapeHtml(view.textOf("header")) & "</h3>" &
    view.children.mapIt(render(it)).join(""), "section")

proc css*(): Css = @[("", @["display: flex", "flex-direction: column", "align-items: flex-start"]),
                     (" > .sectionHeader", @["margin: 0.75rem 0 0.25rem"] & styled("section.header", normal, [
                       ("font-size", "size", "0.75em"), ("font-weight", "weight", "600"),
                       ("color", "color", "var(--secondary, " & colorFallback("secondary") & ")"),
                       ("padding", "padding", "0"), ("text-transform", "case", "none")]))]
