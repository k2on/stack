## .fontDesign(design): the font family, which CSS inherits as SwiftUI does.
import ui
import ../common

proc css*(): Css =
  for design in FontDesign: result.add ($design, @["font-family: " & fontFamily($design)])
