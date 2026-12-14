## .foregroundStyle(role): the theme's color (Color(role:), in foreground_style.swift), which follows light and
## dark mode as it draws.
import ../swift

proc swift*(props: Props): string = ".foregroundStyle(" & themed(props.prop("color", ".primary"), "Color", "role") & ")"
