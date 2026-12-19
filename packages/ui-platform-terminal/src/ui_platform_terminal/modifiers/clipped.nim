## .clipped(): what is drawn inside the view kept to its cells.
import ui
import ../layout

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node =
  result = Node(flexW: inner.flexW, flexH: inner.flexH, measure: proc (o: Offer): Size = inner.size(o))
  result.draw = proc (c: var Canvas, r: Rect) =
    let clip = c.clip
    c.clip = c.clip * r
    inner.draw(c, r)
    c.clip = clip
