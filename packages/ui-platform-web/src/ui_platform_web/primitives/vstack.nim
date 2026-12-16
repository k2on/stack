## vstack(alignment, spacing, children): a flex column, as SwiftUI's VStack: its children as large as their content
## and centered, or aligned to its leading or trailing edge, with 0.5rem between them or its spacing.
import ui
import ../common

proc html*(view: View, render: Render): string =
  stack("div", view, render, "vstack")

proc css*(): Css = @[("", @["display: flex", "flex-direction: column", "align-items: center", "gap: 0.5rem"]),
                     (".align-leading", @["align-items: flex-start"]),
                     (".align-trailing", @["align-items: flex-end"])]
