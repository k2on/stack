## .background(role, opacity): the theme's color variable, or the system color without a theme; with an opacity,
## that color mixed with transparency, as background-<role>-<percent>.
import std/strutils
import ui
import ../common

proc css*(): Css =
  for role in ColorRole: result.add ($role, @["background: var(--" & $role & ", " & colorFallback($role) & ")"])

proc cssFor*(value: string): ClassCss =
  ## The rule for background-<role>-<percent>; a role alone is css's.
  let parts = value.split('-')
  if parts.len != 2 or parts[1] == "" or parts[1][0] notin Digits: return
  @[("$", @["background: color-mix(in srgb, var(--" & parts[0] & ", " & colorFallback(parts[0]) & ") " &
            parts[1] & "%, transparent)"])]
