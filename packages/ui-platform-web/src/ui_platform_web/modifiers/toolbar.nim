## .toolbar(items...): a bar above the view with the title of what it shows (navigationTitle) at the leading end
## and the items at the trailing end, the two taking the room they're given, as a Mac's title bar and window do
## (its `box`). A theme styles the bar (toolbar) and the title (toolbar.title), see ui's PartStyle.
import std/[sequtils, strutils]
import ui
import ../base

proc box*(m: Modifier, inside: View, render: Render): Box =
  ## A div of its own around the view, its bar first: the title of what it's around, leading, as a Mac's title bar
  ## has, then its items.
  let title = navigationTitle(inside)
  (@[], "<div class=\"toolbarItems\">" &
          (if title == "": "" else: "<span class=\"navigationTitle\">" & escapeHtml(title) & "</span>") &
          m.children.mapIt(render(it)).join("") & "</div>")

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss =
  @[("$", @["display: flex", "flex-direction: column", "align-self: stretch", "flex-grow: 1",
            "box-sizing: border-box"]),
    ("$ > .toolbarItems", @["display: flex", "justify-content: flex-end", "align-items: center", "gap: 0.5rem",
                            "box-sizing: border-box"] &
                           styled("toolbar", normal, [("padding", "padding", "0.5rem 1rem"),
                             ("min-height", "height", "auto"), ("background", "background", "none"),
                             ("border-block-start", "border-top", "none"), ("border-block-end", "border-bottom", "none")])),
    # a picker in the bar shows its choice alone, as a Mac's and a phone's menu does: its label only for a screen
    # reader, which names the menu by it
    ("$ > .toolbarItems .picker > span", @["position: absolute", "width: 1px", "height: 1px", "overflow: hidden",
                                           "clip-path: inset(50%)", "white-space: nowrap"]),
    ("$ > .toolbarItems > .navigationTitle", @["margin-right: auto"] &
       styled("toolbar.title", normal, [("font-size", "size", "inherit"), ("font-weight", "weight", "600")]))]
