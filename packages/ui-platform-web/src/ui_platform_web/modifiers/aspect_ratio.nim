## .aspectRatio(width, height): CSS aspect-ratio, its height from its width. Its ratios are any numbers, so its rules
## are made for the classes a page uses: aspectRatio-16-9.
import std/strutils
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss =
  let parts = value.split('-')
  if parts.len != 2: return @[]
  @[("$", @["aspect-ratio: " & parts[0] & " / " & parts[1], "height: auto", "flex-grow: 0"])]
