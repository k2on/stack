## .font(style): a class per text style, sized by the theme's variables in rem, so it follows the reader's text
## size. The text primitive also picks its element by the style (see primitives/text).
import std/options
import ui
import ../common

proc fontAttribute*(m: Modifier): Option[HtmlAttribute] =
  if m.name == "font": some(("class", "font-" & m.prop("style"))) else: none(HtmlAttribute)

proc fontCss*(): seq[ClassRule] =
  for style in TextStyle:
    let f = fontStyle($style)
    let v = "--stack-" & $style
    result.add ("font-" & $style, ".font-" & $style, @["font-size: var(" & v & "-size, " & rem(f.size) & ")",
      "font-weight: var(" & v & "-weight, " & $f.weight & ")", "font-family: var(" & v & "-face, inherit)", "margin: 0"])
