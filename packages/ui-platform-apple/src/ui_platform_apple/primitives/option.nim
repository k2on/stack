## option(value, label, systemImage): a picker's choice, a Text tagged with its value, or with a symbol a Label,
## which the picker shows as the platform shows one (a Mac's segmented control its title alone).
import ../swift

proc swift*(props: Props, children: string): string =
  let symbol = props.prop("systemImage", "")
  (if symbol in ["", "\"\""]: "Text(verbatim: " & props.prop("label") & ")"
   else: "Label { Text(verbatim: " & props.prop("label") & ") } icon: { Image(systemName: " & symbol & ") }") &
    ".tag(" & props.prop("value") & ")"
