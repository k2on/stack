## sidebar(rows...): its rows in a column from the leading edge, each a row of a list as wide as it (see link), the
## path shown's chosen.
import data, ui, ui_platform_terminal, router

proc node*(db: Db): Rule =
  ("sidebar", proc (view: View, ctx: Ctx, build: Build): Node =
    var inside = ctx
    inside.list = true
    inside.selected = current(db)
    var kids: seq[Node]
    for child in view.children: kids.add build(child, inside)
    stack(kids, vertical = true, alignment = -1))
