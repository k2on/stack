## toggle(label, selection, value, on, off): a ListItem of its label with a Switch, on when value is on; switching
## it sends the core the message setting the selection to on or off. With .labelsHidden() the Switch alone; with
## .toggleStyle(button) a FilterChip of its label, selected when on.
import ../kotlin

proc kotlin*(v: ComposeView): string =
  let (on, off) = (v.props.prop("on", "\"true\""), v.props.prop("off", "\"false\""))
  let selection = v.props.prop("selection", "")
  let checked = equals(v.props.prop("value"), on)
  let change = if selection in ["", "\"\""]: "null"
               else: "{ core.set(" & selection & ", if (it) " & on & " else " & off & ") }"
  if v.env.get("toggleStyle") == ".button":
    call("FilterChip", ["selected = " & checked,
      "onClick = " & (if change == "null": "{}" else: "{ core.set(" & selection & ", if (" & checked & ") " & off &
                                                    " else " & on & ") }"),
      "label = " & lambda(v.content), arg("modifier", v.modifier)])
  elif v.env.get("labelsHidden") != "":
    call("Switch", ["checked = " & checked, "onCheckedChange = " & change, arg("modifier", v.modifier)])
  else:
    call("ListItem", ["headlineContent = " & lambda(v.content),
      "trailingContent = " & lambda(call("Switch", ["checked = " & checked, "onCheckedChange = " & change])),
      arg("modifier", v.modifier)])

const takes* = @["toggleStyle", "labelsHidden"]
