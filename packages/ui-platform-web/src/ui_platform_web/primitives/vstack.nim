## vstack(children): a flex column.
import std/options
import ui
import ../[common, attributes]

proc vstackHtml*(view: View, render: Render): Option[string] =
  if view.kind != "vstack": return none(string)
  var children = ""
  for c in view.children: children.add render(c)
  some("<div" & attributes(view, "vstack") & ">" & children & "</div>")

proc vstackCss*(): seq[ClassRule] = @[("vstack", ".vstack", @["display: flex", "flex-direction: column"])]
