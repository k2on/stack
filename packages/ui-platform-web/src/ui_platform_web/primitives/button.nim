## button(label, selection, value): a <button>, as the browser draws it. With a selection, its data-selection and
## data-value say what tapping it sets, for the app to send the message (see router_platform_web's spa).
import std/options
import ui
import ../common

proc html*(view: View, render: Render): string =
  let p = buttonProps(view)
  let action = if p.selection.isNone: "" else:
    " data-selection=\"" & escapeAttribute(p.selection.get) & "\" data-value=\"" &
      escapeAttribute(p.value.get("")) & "\""
  "<button" & attributes(view, "button") & action & ">" & render(view.children[0]) & "</button>"
