## The color of everything inside a view, by role, which the theme fills in, so it follows light and dark mode and
## the theme in use: text("note").foregroundStyle(secondary). As in SwiftUI, it applies to everything inside.
import ../view

propEnum:
  type ColorRole* = enum
    primary,    ## text and icons
    secondary,  ## quieter text
    accent,     ## links, controls and highlights
    surface     ## backgrounds

inherited modifier View.foregroundStyle(color: ColorRole)
