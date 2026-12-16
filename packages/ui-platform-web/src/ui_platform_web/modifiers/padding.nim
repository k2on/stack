## .padding(edges, length): CSS padding, in rem so it follows the text size, or 1rem, SwiftUI's usual amount. Its
## lengths are any number, so its rules are made for the classes a page uses: padding-horizontal-12.
import std/strutils
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): seq[string] =
  ## The declarations for the class padding-<value>: its edges and length, either one left out.
  var (edges, length) = ("", "1rem")
  for part in value.split('-'):
    if part.len > 0 and part[0] in Digits: length = rem(parseInt(part))
    elif part != "": edges = part
  case edges
  of "horizontal": @["padding-inline: " & length]
  of "vertical": @["padding-block: " & length]
  of "top", "bottom": @["padding-" & edges & ": " & length]
  of "leading": @["padding-inline-start: " & length]
  of "trailing": @["padding-inline-end: " & length]
  else: @["padding: " & length]
