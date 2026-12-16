## .foregroundStyle(role): the theme's color (ThemeColor, in foreground_style.swift), which follows light and
## dark mode as it draws.
import ../swift

proc swift*(props: Props): string = ".foregroundStyle(" & themed(props.prop("color", ".primary"), "ThemeColor", "role") & ")"

const swiftEnum* = (name: "ColorRole", swift: "ColorRole", renamed: newSeq[(string, string)]())
