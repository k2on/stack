## spacer(): an empty flex item that takes the stack's free space.
import std/options
import ui
import ../[common, attributes]

proc spacerHtml*(view: View, render: Render): Option[string] =
  if view.kind != "spacer": return none(string)
  some("<div" & attributes(view, "spacer") & "></div>")

proc spacerCss*(): seq[ClassRule] = @[("spacer", ".spacer", @["flex: 1"])]
