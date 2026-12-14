## .fontDesign(design): a class setting the font family, which CSS inherits as SwiftUI does.
import std/options
import ui
import ../common

proc fontDesignAttribute*(m: Modifier): Option[HtmlAttribute] =
  if m.name == "fontDesign": some(("class", "design-" & m.prop("design"))) else: none(HtmlAttribute)

proc fontDesignCss*(): seq[ClassRule] =
  for design in FontDesign: result.add ("design-" & $design, ".design-" & $design, @["font-family: " & fontFamily($design)])
