## picker(label, selection, value, options): a Picker, in SwiftUI's automatic style (a menu, outside a form) unless
## it has .pickerStyle. It shows the value from the model, and choosing sends the core the message that sets the
## selection (Core.selection, in picker.swift).
import ../swift

proc swift*(props: Props, children: string): string =
  "Picker(" & props.prop("label") & ", selection: core.selection(" & props.prop("selection") & ", " &
    props.prop("value") & ")) {\n" & children & "\n}"
