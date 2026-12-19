## A symbol by its SF Symbols name, as SwiftUI's Image(systemName:), at the size of the text around it and in its
## color. Each platform draws its own: Apple the system's symbol; the web an SVG of its own for the names it knows,
## and nothing for another. `label` says what it shows, for a screen reader; without one, it's decoration, as a
## symbol beside words saying the same.
##   systemImage("sidebar.left", label = "Sidebar")
import ../view

primitive systemImage(systemName: string, label: Option[string])

runnableExamples:
  import ui
  let view = hstack(spacing = 4, systemImage("chevron.left"), text("Back"))

runnableExamples:
  import ui
  let view = systemImage("sidebar.left", label = "Sidebar")
