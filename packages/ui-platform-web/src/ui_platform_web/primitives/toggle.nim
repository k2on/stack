## toggle(label, selection, value, on, off): a checkbox in a <label> with the label, checked when value is on. Its
## data-selection, data-on and data-off say what switching it sets, for the app to send the message (see
## router_platform_web's spa); without the app, it still switches, so CSS can follow it (:checked).
import ui
import ../common

proc html*(view: View, render: Render): string =
  let on = if view.prop("on") == "": "true" else: view.prop("on")
  let off = if view.prop("off") == "": "false" else: view.prop("off")
  let action = if view.prop("selection") == "": "" else:
    " data-selection=\"" & escapeAttribute(view.prop("selection")) & "\" data-on=\"" & escapeAttribute(on) &
      "\" data-off=\"" & escapeAttribute(off) & "\""
  element("label", view, "<input type=\"checkbox\"" & action & (if view.prop("value") == on: " checked" else: "") &
          ">" & render(view.children[0]), "toggle")

proc css*(): Css = @[("", @["display: inline-flex", "gap: 0.5em", "align-items: center"])]
