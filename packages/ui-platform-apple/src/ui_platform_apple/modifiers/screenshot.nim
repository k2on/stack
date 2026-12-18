## .screenshot(name): as .accessibilityIdentifier(name), the view identified (.identified), which the fact server
## finds to take its screenshot by; with no name, a screenshot of the whole window, nothing: an annotation for the
## screenshot package alone.
import ../swift

proc swift*(props: Props): string =
  let name = props.prop("name", "")
  if name in ["", "\"\""]: nothing else: ".identified(" & name & ")"
