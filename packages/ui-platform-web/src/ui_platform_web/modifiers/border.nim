## .border(edges): a 1px inset line (a box shadow, so it takes no room, as SwiftUI's border), in the separator
## color iOS has, light and dark. Its class is border, or border-<edges>.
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
  @[("$", @["box-shadow: " & shadows.join(", ")])]
