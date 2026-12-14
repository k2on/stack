## .foregroundStyle(role): the theme's color variable, or the system color without a theme. CSS's color inherits,
## as SwiftUI's foreground style does.
import ui
import ../common

proc css*(): Css =
  for role in ColorRole: result.add ($role, @["color: var(--" & $role & ", " & colorFallback($role) & ")"])
