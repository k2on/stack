## A view that, tapped, sets `selection` to `value`: the platform sends the app that message, as a picker does when
## an option is chosen, and the app's new state comes back down. It has no look of its own; its label is the view
## inside, styled like any other.
import ../view

primitive button(selection: string, value: string, label: View)

runnableExamples:
  import ui
  let view = button("example/tapped", "yes", text("Tap me").foregroundStyle(accent))
