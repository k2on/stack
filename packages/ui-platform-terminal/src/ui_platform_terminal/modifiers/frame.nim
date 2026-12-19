## .frame(maxWidth, maxHeight, alignment): a box of its own around the view, as SwiftUI's: up to maxWidth's points
## wide as columns and maxHeight's as rows, that size where there's room, or all the room there is with infinity,
## with the view placed in it by alignment, centered by default.
import ui
import ../layout

proc limit(m: Modifier, prop: string, vertical: bool): int =
  ## -1 for none, int.high for infinity, else the cells.
  if not m.has(prop): -1
  elif m.intOf(prop) == int.high: int.high
  else: cells(m.intOf(prop), vertical)

proc wrap*(m: Modifier, inner: Node, ctx: Ctx, build: Build, view: View): Node =
  let maxW = m.limit("maxWidth", false)
  let maxH = m.limit("maxHeight", true)
  let alignment = m.enumOf("alignment", "center")
  proc side(offered, max, own: int): int =
    if max < 0: own
    elif max == int.high: (if offered < 0: own else: offered)
    elif offered < 0: min(max, own)
    else: min(max, offered)
  result = Node(flexW: maxW == int.high or (maxW < 0 and inner.flexW),
                flexH: maxH == int.high or (maxH < 0 and inner.flexH))
  result.measure = proc (o: Offer): Size =
    let inside = ((if maxW >= 0 and maxW != int.high and o.w >= 0: min(maxW, o.w) elif maxW >= 0 and maxW != int.high: maxW else: o.w),
                  if maxH >= 0 and maxH != int.high and o.h >= 0: min(maxH, o.h) elif maxH >= 0 and maxH != int.high: maxH else: o.h)
    let own = inner.size(inside)
    (side(o.w, maxW, own.w), side(o.h, maxH, own.h))
  result.draw = proc (c: var Canvas, r: Rect) = inner.draw(c, place(inner, r, alignment))
