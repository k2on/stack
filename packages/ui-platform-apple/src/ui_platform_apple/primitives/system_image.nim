## systemImage(systemName, label): an Image(systemName:), the system's symbol, with the label as what VoiceOver
## reads, or hidden from it without one.
import ../swift

proc swift*(props: Props, children: string): string =
  let label = props.prop("label", "")
  "Image(systemName: " & props.prop("systemName") & ")" &
    (if label in ["", "\"\""]: "\n.accessibilityHidden(true)" else: "\n.accessibilityLabel(" & label & ")")
