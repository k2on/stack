## picker(label, selection, value, options): a labelled <select> with the option for value selected. Its
## data-selection names what choosing sets, for the app to send the message (see router_platform_web's spa). As
## on macOS, it takes the room it's given unless it has .fixedSize() (see pageStylesheet).
import ui
import ../common

proc html*(view: View, render: Render): string =
  var options = ""
  for o in view.children:
    options.add "<option value=\"" & escapeAttribute(o.prop("value")) & "\"" &
      (if o.prop("value") == view.prop("value"): " selected" else: "") & ">" & escapeHtml(o.prop("label")) & "</option>"
  element("label", view, "<span>" & escapeHtml(view.prop("label")) & "</span><select data-selection=\"" &
          escapeAttribute(view.prop("selection")) & "\">" & options & "</select>", "picker")

proc css*(): Css = @[("", @["display: inline-flex", "gap: 0.5em", "align-items: baseline"]),
                     (" select", @["font: inherit", "color: inherit"]),
                     (":not(.fixedSize) select", @["flex-grow: 1"])]
