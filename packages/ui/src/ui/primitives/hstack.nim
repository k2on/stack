## A row of views, as SwiftUI's HStack: centered vertically unless `alignment` says otherwise, with no space
## between them unless `spacing` gives some.
import ../view

propEnum:
  type VerticalAlignment* = enum
    top, center, bottom

primitive hstack(alignment: Option[VerticalAlignment], spacing: Option[int], children: varargs[View])

runnableExamples:
  import ui
  let view = hstack(text("One"), text("Two"))
