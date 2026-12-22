## .screenshot(name): as .accessibilityIdentifier(name), the view's rect kept by its name, for a tool's screenshot
## of it; with no name, a screenshot of the whole window, nothing to keep.
import ui
import ../layout
import accessibility_identifier

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node =
  if m.textOf("name") == "": inner else: named(m.textOf("name"), inner)
