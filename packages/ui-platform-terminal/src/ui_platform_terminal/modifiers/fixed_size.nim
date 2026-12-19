## .fixedSize(): nothing more, as a terminal's controls keep to their content's size already.
import ui
import ../layout

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node = inner
