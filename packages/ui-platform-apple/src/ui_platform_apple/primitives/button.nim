## button(selection, value, label): a Button, as SwiftUI draws it, that sends the core the message setting the
## selection.
import ../swift

proc swift*(props: Props, children: string): string =
  "Button {\n    core.update(.set(" & props.prop("selection") & ", " & props.prop("value") & "))\n} label: {\n" &
    children & "\n}"
