## option(value, label): a picker's choice, a Text tagged with its value.
import ../swift

proc swift*(props: Props, children: string): string =
  "Text(verbatim: " & props.prop("label") & ").tag(" & props.prop("value") & ")"
