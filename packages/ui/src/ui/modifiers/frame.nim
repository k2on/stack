## A box around a view, as SwiftUI's .frame: up to `maxWidth` wide and `maxHeight` high, in points, or as large as
## there's room for with `infinity`, with the view placed in it by `alignment`, centered by default.
##   page.frame(maxWidth = 700, alignment = leading)
##   root.frame(maxWidth = infinity, maxHeight = infinity, alignment = topLeading)
import ../view

const infinity* = int.high
  ## As large as there's room for.

propEnum:
  type Alignment* = enum
    topLeading, top, topTrailing, leading, center, trailing, bottomLeading, bottom, bottomTrailing

modifier View.frame(maxWidth: Option[int], maxHeight: Option[int], alignment: Option[Alignment])
