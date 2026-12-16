## .frame(maxWidth): CSS max-width, in rem so it follows the text size. Its widths are any number, so its rules are
## made for the classes a page uses: frame-600.
import std/strutils
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): seq[string] =
  if value.len > 0 and value[0] in Digits: @["max-width: " & rem(parseInt(value))] else: @[]
