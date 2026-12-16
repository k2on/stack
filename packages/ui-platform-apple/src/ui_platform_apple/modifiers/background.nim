## .background(role): the theme's color, as for the foreground.
import ../swift

proc swift*(props: Props): string = ".background(" & themed(props.prop("color", ".surface"), "ThemeColor", "role") & ")"
