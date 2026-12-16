## vstack(alignment, spacing, children): a flex column, as SwiftUI's VStack: its children as large as their content
## and centered, or aligned to its leading or trailing edge, with nothing between them unless its spacing says.
import ui
import ../common

proc html*(view: View, render: Render): string =
  stack("div", view, render, "vstack")

proc css*(): Css = @[("", @["display: flex", "flex-direction: column", "align-items: center"]),
                     (".align-leading", @["align-items: flex-start"]),
                     (".align-trailing", @["align-items: flex-end"])]
