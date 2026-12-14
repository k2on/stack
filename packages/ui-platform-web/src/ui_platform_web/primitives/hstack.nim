## hstack(children): a flex row.
import std/options
import ui
import ../[common, attributes]

proc hstackHtml*(view: View, render: Render): Option[string] =
  if view.kind != "hstack": return none(string)
  var children = ""
  for c in view.children: children.add render(c)
  some("<div" & attributes(view, "hstack") & ">" & children & "</div>")

proc hstackCss*(): seq[ClassRule] = @[("hstack", ".hstack", @["display: flex", "flex-direction: row"])]
