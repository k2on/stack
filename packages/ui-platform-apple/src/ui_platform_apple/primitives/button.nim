## button(label, selection, value): a Button, as SwiftUI draws it. With a selection, tapping it sends the core the
## message setting the selection to the value, and it is tagged with the value, so a list selecting the same thing
## (router's sidebar) highlights its row when the value is chosen.
import std/strutils
import ../swift

proc swift*(props: Props, children: string): string =
  let selection = props.prop("selection", "")
  let action = if selection in ["", "\"\""]: ""
               elif selection.startsWith("\""): " core.update(.set(" & selection & ", " & props.prop("value") & ")) "
               else:
                 # from the model, where "" is none
                 "\n    if !" & selection & ".isEmpty { core.update(.set(" & selection & ", " & props.prop("value") & ")) }\n"
  # its frame under its value too, where a screenshot's pointer can go (see Screenshots)
  let tag = if action == "": "" else: "\n.tag(" & props.prop("value") & ")\n.framed(\"tag:\" + String(describing: " &
                                      props.prop("value") & "))"
  "Button {" & action & "} label: {\n" & children & "\n}" & tag
