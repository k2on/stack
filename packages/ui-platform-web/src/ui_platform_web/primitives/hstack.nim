## hstack(alignment, spacing, children): a flex row, as SwiftUI's HStack: its children as large as their content
## and centered vertically, or aligned to its top or bottom, with 0.5rem between them or its spacing.
import ui
import ../common

proc html*(view: View, render: Render): string =
  stack("div", view, render, "hstack")

proc css*(): Css = @[("", @["display: flex", "flex-direction: row", "align-items: center", "gap: 0.5rem"]),
                     (".align-top", @["align-items: flex-start"]),
                     (".align-bottom", @["align-items: flex-end"])]
