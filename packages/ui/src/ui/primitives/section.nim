## Views under a header, as SwiftUI's Section: in a list or a sidebar, a group of its rows with the header over
## them, as a sidebar groups its links.
import ../view

primitive section(header: string, content: varargs[View])

runnableExamples:
  import ui
  let view = section("Fruit", text("Apple"), text("Pear"))
