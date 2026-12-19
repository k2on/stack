## picker(label, selection, value, options): a labelled <select> with the option for value selected, or, with
## .pickerStyle(segmented) or (tabs), a row of radio buttons, the value's checked. Its controls'
## data-selection names what choosing sets, for the app to send the message (see router_platform_web's spa). As on
## macOS, a menu takes the room it's given unless it has .fixedSize() (see pageStylesheet).
import std/sequtils
import ui
import ../common, ../symbols

var groups = 0
  ## Segmented pickers drawn so far, to name each one's radios a group of their own

proc html*(view: View, render: Render): string =
  let selection = escapeAttribute(view.textOf("selection"))
  if view.modifiers.anyIt(it.name == "pickerStyle" and it.enumOf("style") in ["segmented", "tabs"]):
    # the radios are one group, named by what they set and this picker's number: two pickers setting the same
    # thing (an example's device each) are two groups, each showing the value checked, not one whose single
    # checked radio leaves the other picker with none. CSS follows them (:checked)
    inc groups
    let group = escapeAttribute(view.textOf("selection") & "#" & $groups)
    var radios = ""
    for o in view.children:
      # an option's own classes, as one a state of the page shows (router_platform_web's switches)
      radios.add "<label" & attributes(o) & "><input type=\"radio\" name=\"" & group & "\" value=\"" & escapeAttribute(o.textOf("value")) &
        "\" data-selection=\"" & selection & "\"" & (if o.textOf("value") == view.textOf("value"): " checked" else: "") &
        ">" & svg(o.textOf("systemImage"), " class=\"systemImage\" aria-hidden=\"true\"") &
        "<span>" & escapeHtml(o.textOf("label")) & "</span></label>"
    return element("div", view, "<span>" & escapeHtml(view.textOf("label")) & "</span><div role=\"radiogroup\" aria-label=\"" &
      escapeAttribute(view.textOf("label")) & "\">" & radios & "</div>", "picker")
  var options = ""
  for o in view.children:
    options.add "<option" & attributes(o) & " value=\"" & escapeAttribute(o.textOf("value")) & "\"" &
      (if o.textOf("value") == view.textOf("value"): " selected" else: "") & ">" & escapeHtml(o.textOf("label")) & "</option>"
  element("label", view, "<span>" & escapeHtml(view.textOf("label")) & "</span><select data-selection=\"" &
          selection & "\">" & options & "</select>", "picker")

proc css*(): Css = @[("", @["display: inline-flex", "gap: 0.5em", "align-items: baseline"]),
                     (" select", @["font: inherit", "color: inherit"]),
                     (":not(.fixedSize) select", @["flex-grow: 1"]),
                     # segmented: its options' radio buttons in a row, as the browser draws them (no platform's
                     # look yet)
                     (" [role=radiogroup]", @["display: inline-flex", "gap: 0.75em"]),
                     (" [role=radiogroup] label", @["display: inline-flex", "align-items: center", "gap: 0.25em"])]
