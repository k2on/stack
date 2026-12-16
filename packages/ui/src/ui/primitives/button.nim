## A view that, tapped, sets `selection` to `value`. Views are data, written to HTML and sent to Swift, so a button
## can't hold code to run when tapped; it holds the message instead: which attribute to set, and to what. The
## platform sends the app that message, as a picker does when an option is chosen, and the app's new state comes
## back down. Each platform draws its own button around the label.
import ../view

primitive button(selection: string, value: string, label: View)

runnableExamples:
  import ui
  let view = button("example/tapped", "yes", text("Tap me"))
