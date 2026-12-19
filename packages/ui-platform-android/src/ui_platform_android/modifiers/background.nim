## .background(color, opacity): Modifier.background, in Material's color for the role, at the opacity, in percent,
## if one is given.
import std/strutils
import ../kotlin

proc kotlin*(props: Props): Applied =
  let role = props.prop("color", ".surface")
  let color = if role.literal != "": colorRole(role.literal) else: fromModel(role, "a background's color")
  let opacity = props.prop("opacity", "")
  modifier("background(" & color & (if opacity == "": "" else: ".copy(alpha = " &
    (try: formatFloat(parseInt(opacity) / 100, precision = -1) & "f" except ValueError: opacity & " / 100f") & ")") & ")")
