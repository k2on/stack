## .font(style): the theme's font for a text style, .font(Font(style: .title)).
import std/options
import ../swift

proc fontSwift*(name: string, props: seq[(string, string)]): Option[string] =
  if name != "font": return none(string)
  some(".font(" & themed(props.prop("style").get(".body"), "Font", "style") & ")")

const fontSupport* = staticRead("font.swift")
  ## Font(style:), which reads the theme in use.
