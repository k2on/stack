## picker(label, selection, value, options): a Picker with the menu style. It shows the value from the model, and
## choosing sends the app the message that sets the selection (see exportSelect); each option is a tagged Text.
import std/options
import ../swift

proc pickerSwift*(view: string, props: seq[(string, string)], children: string): Option[string] =
  case view
  of "picker":
    some("Picker(" & props.prop("label").get("\"\"") & ", selection: stackSelection(" &
         props.prop("selection").get("\"\"") & ", " & props.prop("value").get("\"\"") & ")) {\n" & children &
         "\n}\n.pickerStyle(.menu)")
  of "option": some("Text(verbatim: " & props.prop("label").get("\"\"") & ").tag(" & props.prop("value").get("\"\"") & ")")
  else: none(string)

const pickerSupport* = staticRead("picker.swift")
  ## stackSelection, which calls the app's stack_select; only in apps that use a picker, which export it.

template exportSelect*(select: untyped) =
  ## Exports stack_select(name, value), which pickers call when the reader chooses: `select` is a proc from what
  ## the picker sets and the value chosen, which sends the app the message.
  proc stackSelectSwift(name, value: cstring) {.exportc: "stack_select".} = select($name, $value)
