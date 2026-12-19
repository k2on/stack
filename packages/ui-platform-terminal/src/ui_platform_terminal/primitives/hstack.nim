## hstack(alignment, spacing, children): a row, as SwiftUI's HStack (see layout's stack): its children at their
## sizes, those that flex sharing the room left, centered vertically unless it says top or bottom, with spacing's
## points between them as columns.
import ui
import ../layout

proc node*(view: View, ctx: Ctx, build: Build): Node =
  var kids: seq[Node]
  for child in view.children: kids.add build(child, ctx)
  let alignment = case view.prop("alignment")
    of "top": -1
    of "bottom": 1
    else: 0
  stack(kids, vertical = false, cells(parseIntOr(view.prop("spacing"))), alignment)
