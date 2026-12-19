## .toggleStyle(style), inherited: toggles inside draw as buttons (see primitives/toggle).
import ui
import ../layout

proc inherit*(m: Modifier, ctx: var Ctx) = ctx.toggleStyle = m.enumOf("style")

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node = inner
