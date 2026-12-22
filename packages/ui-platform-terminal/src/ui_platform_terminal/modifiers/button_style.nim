## .buttonStyle(style), inherited: buttons inside draw borderless, their label alone (see primitives/button).
import ui
import ../layout

proc inherit*(m: Modifier, ctx: var Ctx) = ctx.buttonStyle = m.enumOf("style")

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node = inner
