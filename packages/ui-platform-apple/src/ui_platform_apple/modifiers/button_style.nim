## .buttonStyle(style): SwiftUI's own; a style from the model by name (buttonStyle(named:), in button_style.swift).
import std/strutils
import ../swift

proc swift*(props: Props): string =
  let style = props.prop("style", ".automatic")
  if style.startsWith("."): ".buttonStyle(" & style & ")" else: ".buttonStyle(named: " & style & ")"
