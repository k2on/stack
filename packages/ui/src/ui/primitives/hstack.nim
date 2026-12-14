## A row of views.
import ../view

primitive hstack(children: varargs[View])

runnableExamples:
  import ui
  let view = hstack(text("One"), text("Two"))
