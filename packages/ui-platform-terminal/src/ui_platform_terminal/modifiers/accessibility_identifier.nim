## .accessibilityIdentifier(identifier): the view's rect kept by its identifier, for a tool to find it by (see
## io's Handlers.find).
import ui
import ../layout

proc named*(name: string, inner: Node): Node =
  ## The node, its rect kept under the name as it is drawn.
  result = Node(flexW: inner.flexW, flexH: inner.flexH, measure: proc (o: Offer): Size = inner.size(o))
  result.draw = proc (c: var Canvas, r: Rect) =
    c.named.add (name, r, c.region)
    inner.draw(c, r)

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node = named(m.textOf("identifier"), inner)
