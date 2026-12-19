## picker(label, selection, value, options): SwiftUI's Picker, in its automatic style (a menu, outside a form)
## unless it has .pickerStyle. It shows the value from the model, and choosing sends the core the message that sets
## the selection (Core.selection, in picker.swift). With .pickerStyle(tabs) on it, which isn't one of SwiftUI's
## styles, it is a TabsPicker (picker.swift) instead.
import ../swift

proc swift*(props: Props, children: string): string =
  let view = if props.prop("pickerStyle.style", "") == ".tabs": "TabsPicker(" else: "Picker("
  view & props.prop("label") & ", selection: core.selection(" & props.prop("selection") & ", " &
    props.prop("value") & ")) {\n" & children & "\n}"
