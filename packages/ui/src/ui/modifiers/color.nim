## Colors by role, which the theme fills in, so they follow light and dark mode and the theme in use:
## text("note").foregroundStyle(secondary), vstack(...).background(surface).
import ../view

propEnum:
  type ColorRole* = enum
    primary,    ## text and icons
    secondary,  ## quieter text
    accent,     ## links, controls and highlights
    surface     ## backgrounds

# As in SwiftUI, the foreground style applies to everything inside the view; a background only to the view.
inherited modifier View.foregroundStyle(color: ColorRole)
modifier View.background(color: ColorRole)
