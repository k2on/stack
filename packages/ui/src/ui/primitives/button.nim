## A simple button.
import ../view

primitive button(label: View, selection: Option[string], value: Option[string])

runnableExamples:
  import ui
  let view = button(text("Tap me"))
