## A column of views, as SwiftUI's VStack: centered unless `alignment` says otherwise, with no space between
## them unless `spacing` gives some.
import ../view

propEnum:
  type HorizontalAlignment* = enum
    leading, center, trailing

primitive vstack(alignment: Option[HorizontalAlignment], spacing: Option[int], children: varargs[View])

runnableExamples:
  import ui
  let view = vstack(text("One"), text("Two"))
