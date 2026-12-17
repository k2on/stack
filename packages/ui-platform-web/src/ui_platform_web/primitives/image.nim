## image(source, label): an <img> of the source with the label as its alt text, at its own size.
import ui
import ../common

proc html*(view: View, render: Render): string =
  "<img src=\"" & escapeAttribute(view.prop("source")) & "\" alt=\"" & escapeAttribute(view.prop("label")) & "\"" &
    attributes(view, "image") & ">"

proc css*(): Css = @[("", @["display: block"])]
