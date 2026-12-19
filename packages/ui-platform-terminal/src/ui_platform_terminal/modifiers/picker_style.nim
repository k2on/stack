## .pickerStyle(style): the picker draws it (see primitives/picker).
import ui
import ../layout

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node = inner
