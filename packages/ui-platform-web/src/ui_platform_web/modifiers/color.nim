## .foregroundStyle(role) and .background(role): classes using the theme's color variables, with system colors
## for pages without a theme. The foreground inherits, as SwiftUI's does.
import std/options
import ui
import ../common

proc colorAttribute*(m: Modifier): Option[HtmlAttribute] =
  case m.name
  of "foregroundStyle": some(("class", "fg-" & m.prop("color")))
  of "background": some(("class", "bg-" & m.prop("color")))
  else: none(HtmlAttribute)

proc colorCss*(): seq[ClassRule] =
  for role in ColorRole:
    result.add ("fg-" & $role, ".fg-" & $role, @["color: var(--stack-" & $role & ", " & colorFallback($role) & ")"])
  for role in ColorRole:
    result.add ("bg-" & $role, ".bg-" & $role, @["background: var(--stack-" & $role & ", " & colorFallback($role) & ")"])
