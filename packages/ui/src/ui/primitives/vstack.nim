## A column of views.
import ../view

primitive vstack(children: varargs[View])

runnableExamples:
  import ui
  let view = vstack(text("One"), text("Two"))
