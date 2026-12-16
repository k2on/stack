## .toggleStyle(style): SwiftUI's own. Each style is a type of its own in SwiftUI, so the style is given, not from
## the model.
import std/strutils
import ../swift

proc swift*(props: Props): string =
  let style = props.prop("style", ".automatic")
  if not style.startsWith("."):
    raise newException(ValueError, "toggleStyle's style is given in the view, not computed: SwiftUI's styles are types")
  ".toggleStyle(" & style & ")"
