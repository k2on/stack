## .labelsHidden(): the picker leaves its label out (see primitives/picker).
import ui
import ../layout

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node = inner
