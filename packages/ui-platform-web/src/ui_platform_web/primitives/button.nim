## button(selection, value, label): a <button>, unstyled, whose data-selection and data-value say what tapping it
## sets, for the app to send the message (see router_platform_web's spa).
import ui
import ../common

proc html*(view: View, render: Render): string =
  "<button" & attributes(view, "button") & " data-selection=\"" & escapeAttribute(view.prop("selection")) &
    "\" data-value=\"" & escapeAttribute(view.prop("value")) & "\">" & render(view.children[0]) & "</button>"

proc css*(): Css = @[("", @["all: unset", "cursor: pointer"])]
