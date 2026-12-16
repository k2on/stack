## toggle(label, selection, value, on, off): a Toggle, on when value is on; switching it sends the core the message
## setting the selection to on or off (Core.isOn, in toggle.swift).
import ../swift

proc swift*(props: Props, children: string): string =
  let (on, off) = (props.prop("on", "\"true\""), props.prop("off", "\"false\""))
  "Toggle(isOn: core.isOn(" & props.prop("selection") & ", " & props.prop("value") & ", " & on & ", " & off &
    ")) {\n" & children & "\n}"
