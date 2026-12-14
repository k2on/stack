## .font(style): sized by the theme's variables in rem, so it follows the reader's text size. The text primitive
## also picks its element by the style (see primitives/text).
import ui
import ../common

proc css*(): Css =
  for style in TextStyle:
    let f = fontStyle($style)
    let v = "--" & $style
    result.add ($style, @["font-size: var(" & v & "-size, " & rem(f.size) & ")",
      "font-weight: var(" & v & "-weight, " & $f.weight & ")", "font-family: var(" & v & "-face, inherit)", "margin: 0"])
