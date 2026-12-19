## toggle(label, selection, value, on, off): a checkbox in a <label> with the label, checked when value is on. Its
## data-selection, data-on and data-off say what switching it sets, for the app to send the message (see
## router_platform_web's spa); without the app, it still switches, so CSS can follow it (:checked).
import std/options
import ui
import ../common

proc html*(view: View, render: Render): string =
  let p = toggleProps(view)
  let (on, off) = (p.on.get("true"), p.off.get("false"))
  let action = if p.selection.isNone: "" else:
    " data-selection=\"" & escapeAttribute(p.selection.get) & "\" data-on=\"" & escapeAttribute(on) &
      "\" data-off=\"" & escapeAttribute(off) & "\""
  element("label", view, "<input type=\"checkbox\"" & action & (if p.value.get("") == on: " checked" else: "") &
          ">" & render(view.children[0]), "toggle")

proc css*(): Css = @[("", @["display: inline-flex", "gap: 0.5em", "align-items: center"])]
