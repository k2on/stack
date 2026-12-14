## picker(label, selection, value, options): a labelled <select> with the option for value selected. Its
## data-selection names what choosing sets, for the app to send the message (see router_platform_web's spa).
import std/options
import ui
import ../[common, attributes]

proc pickerHtml*(view: View, render: Render): Option[string] =
  if view.kind != "picker": return none(string)
  var options = ""
  for o in view.children:
    options.add "<option value=\"" & escapeAttribute(o.prop("value")) & "\"" &
      (if o.prop("value") == view.prop("value"): " selected" else: "") & ">" & escapeHtml(o.prop("label")) & "</option>"
  some("<label" & attributes(view, "picker") & "><span>" & escapeHtml(view.prop("label")) & "</span><select " &
       "data-selection=\"" & escapeAttribute(view.prop("selection")) & "\">" & options & "</select></label>")

proc pickerCss*(): seq[ClassRule] =
  @[("picker", ".picker", @["display: inline-flex", "gap: 0.5em", "align-items: baseline"]),
    ("picker", ".picker select", @["font: inherit", "color: inherit"])]
