## A row of views, as SwiftUI's HStack: centered vertically unless `alignment` says otherwise, with the platform's
## usual space between them unless `spacing` gives one.
import ../view

propEnum:
  type VerticalAlignment* = enum
    top, center, bottom

primitive hstack(alignment: Option[VerticalAlignment], spacing: Option[int], children: varargs[View])

runnableExamples:
  import ui
  let view = hstack(text("One"), text("Two"))
