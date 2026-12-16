## button(label, selection, value): a Button, as SwiftUI draws it. With a selection, tapping it sends the core the
## message setting the selection to the value, and it is tagged with the value, so a list selecting the same thing
## (router's sidebar) highlights its row when the value is chosen.
import ../swift

proc swift*(props: Props, children: string): string =
  let action = if props.prop("selection", "") == "": "" else:
    "\n    let selection: String = " & props.prop("selection") & "\n" &
      "    if !selection.isEmpty { core.update(.set(selection, " & props.prop("value") & ")) }\n"
  let tag = if action == "": "" else: "\n.tag(" & props.prop("value") & ")"
  "Button {" & action & "} label: {\n" & children & "\n}" & tag
