## .background(role): the theme's color variable, or the system color without a theme.
import ui
import ../common

proc css*(): Css =
  for role in ColorRole: result.add ($role, @["background: var(--" & $role & ", " & colorFallback($role) & ")"])
