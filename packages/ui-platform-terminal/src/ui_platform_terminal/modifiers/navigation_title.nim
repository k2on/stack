## .navigationTitle(title): the toolbar around the view shows it (see modifiers/toolbar), and a split view's list,
## where it shows one alone (router_platform_terminal's).
import ui
import ../layout

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node = inner
