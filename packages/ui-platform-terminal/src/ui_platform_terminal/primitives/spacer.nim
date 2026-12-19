## spacer(): the room its stack has left, at least a cell, along the stack (see layout's stack).
import ui
import ../layout

proc node*(view: View, ctx: Ctx, build: Build): Node =
  result = empty()
  result.spacer = true
