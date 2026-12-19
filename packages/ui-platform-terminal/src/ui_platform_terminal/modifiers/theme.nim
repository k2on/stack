## .theme(name): nothing yet, as the terminal draws in its own colors (see themes).
import ui
import ../layout

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node = inner
