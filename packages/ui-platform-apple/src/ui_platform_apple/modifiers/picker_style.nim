## .pickerStyle(style): SwiftUI's own. Each style is a type of its own in SwiftUI, so the style is given, not from
## the model.
import std/strutils
import ../swift

proc swift*(props: Props): string =
  let style = props.prop("style", ".automatic")
  if not style.startsWith("."):
    raise newException(ValueError, "pickerStyle's style is given in the view, not computed: SwiftUI's styles are types")
  # tabs isn't SwiftUI's: StackPicker (primitives/picker.swift) draws them, told by the environment
  if style == ".tabs": ".environment(\\.stackPickerTabs, true)" else: ".pickerStyle(" & style & ")"
