## button(label, selection, value): a <button>, as the browser draws it. With a selection, its data-selection and
## data-value say what tapping it sets, for the app to send the message (see router_platform_web's spa).
import ui
import ../common

proc html*(view: View, render: Render): string =
  let action = if not view.has("selection"): "" else:
    " data-selection=\"" & escapeAttribute(view.textOf("selection")) & "\" data-value=\"" &
      escapeAttribute(view.textOf("value")) & "\""
  "<button" & attributes(view, "button") & action & ">" & render(view.children[0]) & "</button>"
