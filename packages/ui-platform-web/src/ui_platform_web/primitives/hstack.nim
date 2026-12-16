## hstack(alignment, spacing, children): a flex row, as SwiftUI's HStack: its children as large as their content
## and centered vertically, or aligned to its top or bottom, with nothing between them unless its spacing says.
import ui
import ../common

proc html*(view: View, render: Render): string =
  stack("div", view, render, "hstack")

proc css*(): Css = @[("", @["display: flex", "flex-direction: row", "align-items: center"]),
                     (".align-top", @["align-items: flex-start"]),
                     (".align-bottom", @["align-items: flex-end"])]
