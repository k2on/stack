## .foregroundStyle(role) and .background(role): the theme's colors, which follow light and dark mode as they
## draw.
import std/options
import ../swift

proc colorSwift*(name: string, props: seq[(string, string)]): Option[string] =
  case name
  of "foregroundStyle": some(".foregroundStyle(" & themed(props.prop("color").get(".primary"), "Color") & ")")
  of "background": some(".background(" & themed(props.prop("color").get(".surface"), "Color") & ")")
  else: none(string)

const colorSupport* = staticRead("color.swift")
  ## StackColor and Color.stack, which read the theme in use.
