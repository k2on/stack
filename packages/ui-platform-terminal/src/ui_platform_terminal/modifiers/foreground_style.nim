## .foregroundStyle(role), inherited: the text inside in the role's color (see themes).
import std/strutils
import ui
import ../[layout, themes]

proc inherit*(m: Modifier, ctx: var Ctx) =
  ctx.look = ctx.appearance.foreground(parseEnum[ColorRole](m.enumOf("color"), primary)).over(ctx.look)

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node = inner
