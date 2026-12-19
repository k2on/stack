## vstack(alignment, spacing, children): a column, as SwiftUI's VStack (see layout's stack): its children at their
## sizes, those that flex sharing the room left, centered unless it says leading or trailing, with spacing's points
## between them as rows.
import ui
import ../layout

proc node*(view: View, ctx: Ctx, build: Build): Node =
  var kids: seq[Node]
  for child in view.children: kids.add build(child, ctx)
  let alignment = case view.prop("alignment")
    of "leading": -1
    of "trailing": 1
    else: 0
  stack(kids, vertical = true, cells(parseIntOr(view.prop("spacing")), vertical = true), alignment)
