## Empty space that grows to fill its stack, pushing its siblings apart.
import ../view

primitive spacer()

runnableExamples:
  import ui
  let view = hstack(text("Left"), spacer(), text("Right"))
