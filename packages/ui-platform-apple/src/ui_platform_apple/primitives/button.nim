## button(selection, value, label): a plain Button that sends the core the message setting the selection.
import ../swift

proc swift*(props: Props, children: string): string =
  "Button {\n    core.update(.set(" & props.prop("selection") & ", " & props.prop("value") & "))\n} label: {\n" &
    children & "\n}\n.buttonStyle(.plain)"
