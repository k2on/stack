## .fontDesign(design): nothing, as a terminal's text is in its one font, monospaced.
import ui
import ../layout

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node = inner
