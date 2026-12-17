## .background(role, opacity): the theme's color, as for the foreground, at the opacity, in percent, if one is given.
import ../swift

proc swift*(props: Props): string =
  let opacity = props.prop("opacity", "")
  ".background(" & themed(props.prop("color", ".surface"), "ThemeColor", "role") &
    (if opacity == "": "" else: ".opacity(Double(" & opacity & ") / 100)") & ")"
