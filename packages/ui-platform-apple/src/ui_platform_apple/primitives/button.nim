## button(label, selection, value): a Button, as SwiftUI draws it. With a selection, tapping it sends the core the
## message setting the selection to the value.
import ../swift

proc swift*(props: Props, children: string): string =
  let action = if props.prop("selection", "") == "": "" else:
    "\n    let selection: String = " & props.prop("selection") & "\n" &
      "    if !selection.isEmpty { core.update(.set(selection, " & props.prop("value") & ")) }\n"
  "Button {" & action & "} label: {\n" & children & "\n}"
