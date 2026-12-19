## .font(style): the text draws it (see primitives/text), bold or dim, as a terminal has one size of text.
import ui
import ../layout

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node = inner
