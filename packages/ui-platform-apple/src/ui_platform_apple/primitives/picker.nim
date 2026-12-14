## picker(label, selection, value, options): a Picker with the menu style. It shows the value from the model, and
## choosing sends the core the message that sets the selection; each option is a tagged Text.
import std/options
import ../swift

proc pickerSwift*(view: string, props: seq[(string, string)], children: string): Option[string] =
  case view
  of "picker":
    some("Picker(" & props.prop("label").get("\"\"") & ", selection: core.selection(" &
         props.prop("selection").get("\"\"") & ", " & props.prop("value").get("\"\"") & ")) {\n" & children &
         "\n}\n.pickerStyle(.menu)")
  of "option": some("Text(verbatim: " & props.prop("label").get("\"\"") & ").tag(" & props.prop("value").get("\"\"") & ")")
  else: none(string)

const pickerSupport* = staticRead("picker.swift")
  ## Core.selection, for the views that use a picker.
