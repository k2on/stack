## picker(label, selection, value, options): a labelled <select> with the option for value selected, or, with
## .pickerStyle(segmented), a row of radio buttons drawn as one segmented control, the value's checked. Its controls'
## data-selection names what choosing sets, for the app to send the message (see router_platform_web's spa). As on
## macOS, a menu takes the room it's given unless it has .fixedSize() (see pageStylesheet).
import std/sequtils
import ui
import ../common

proc html*(view: View, render: Render): string =
  let selection = escapeAttribute(view.prop("selection"))
  if view.modifiers.anyIt(it.name == "pickerStyle" and it.prop("style") == "segmented"):
    # the radios are named by what they set, so they are one group; each is in its segment, hidden but there for
    # the keyboard and for CSS to follow (:checked)
    var radios = ""
    for o in view.children:
      # an option's own classes, as one a state of the page shows (router_platform_web's switches)
      radios.add "<label" & attributes(o) & "><input type=\"radio\" name=\"" & selection & "\" value=\"" & escapeAttribute(o.prop("value")) &
        "\" data-selection=\"" & selection & "\"" & (if o.prop("value") == view.prop("value"): " checked" else: "") &
        "><span>" & escapeHtml(o.prop("label")) & "</span></label>"
    return element("div", view, "<span>" & escapeHtml(view.prop("label")) & "</span><div role=\"radiogroup\" aria-label=\"" &
      escapeAttribute(view.prop("label")) & "\">" & radios & "</div>", "picker")
  var options = ""
  for o in view.children:
    options.add "<option" & attributes(o) & " value=\"" & escapeAttribute(o.prop("value")) & "\"" &
      (if o.prop("value") == view.prop("value"): " selected" else: "") & ">" & escapeHtml(o.prop("label")) & "</option>"
  element("label", view, "<span>" & escapeHtml(view.prop("label")) & "</span><select data-selection=\"" &
          selection & "\">" & options & "</select>", "picker")

proc css*(): Css = @[("", @["display: inline-flex", "gap: 0.5em", "align-items: baseline"]),
                     (" select", @["font: inherit", "color: inherit"]),
                     (":not(.fixedSize) select", @["flex-grow: 1"]),
                     # segmented: the options in a rounded row, the chosen one's segment filled
                     (" [role=radiogroup]", @["display: inline-flex", "gap: 2px", "padding: 2px", "border-radius: 0.5em",
                       "background: color-mix(in srgb, currentColor 8%, transparent)"]),
                     (" [role=radiogroup] label", @["position: relative", "padding: 0.1em 0.75em",
                       "border-radius: 0.375em", "cursor: pointer"]),
                     (" [role=radiogroup] input", @["position: absolute", "inset: 0", "margin: 0", "opacity: 0",
                       "cursor: pointer"]),
                     (" [role=radiogroup] label:has(input:checked)", @["background: Canvas",
                       "box-shadow: 0 1px 2px color-mix(in srgb, currentColor 25%, transparent)"]),
                     (" [role=radiogroup] label:has(input:focus-visible)", @["outline: 2px solid AccentColor"])]
