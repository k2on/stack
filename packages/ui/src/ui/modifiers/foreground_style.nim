## The color of everything inside a view, by role, which the theme fills in, so it follows light and dark mode and
## the theme in use: text("note").foregroundStyle(secondary). As in SwiftUI, it applies to everything inside.
import ../view

propEnum:
  type ColorRole* = enum
    primary,    ## text and icons
    secondary,  ## quieter text
    accent,            ## links, controls and highlights
    surface,           ## backgrounds
    separator,         ## lines between things: a sidebar's edge, under a toolbar
    secondarySurface,  ## a quieter background: a sidebar's
    selection,         ## what is chosen: a sidebar's row
    bar,               ## a bar's background: a toolbar's
    raised             ## a background raised above another: a grouped list's rows

inherited modifier View.foregroundStyle(color: ColorRole)
