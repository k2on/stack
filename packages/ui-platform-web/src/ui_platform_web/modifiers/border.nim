## .border(edges): a 1px line, in the separator color iOS has, light and dark: an inset box shadow on a layer over
## the view (its ::after), as SwiftUI's border is an overlay, so it takes no room and nothing inside covers it, as
## a picture filling the view would the view's own shadow. Its class is border, or border-<edges>.
import std/strutils
import ../common

proc css*(): Css = @[]

const line = "light-dark(rgba(60, 60, 67, 0.29), rgba(84, 84, 88, 0.6))"

proc cssFor*(edges: string): ClassCss =
  let shadows = case edges
    of "top": @["inset 0 1px 0 " & line]
    of "bottom": @["inset 0 -1px 0 " & line]
    of "leading": @["inset 1px 0 0 " & line]
    of "trailing": @["inset -1px 0 0 " & line]
    of "vertical": @["inset 0 1px 0 " & line, "inset 0 -1px 0 " & line]
    of "horizontal": @["inset 1px 0 0 " & line, "inset -1px 0 0 " & line]
    else: @["inset 0 0 0 1px " & line]
  @[("$", @["position: relative"]),
    ("$::after", @["content: \"\"", "position: absolute", "inset: 0", "pointer-events: none",
                   "box-shadow: " & shadows.join(", ")])]
