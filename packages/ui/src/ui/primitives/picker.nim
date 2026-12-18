## A choice of one value from a list, shown as a dropdown menu, like SwiftUI's Picker with the menu style. It shows
## `value`, which comes down from the app's state like any other prop. `selection` names what choosing an option
## sets, e.g. an attribute in the app's data: the platform sends the app that message, and the app's new state
## comes back down as the value.
import ../view

primitive picker(label: string, selection: string, value: string, options: varargs[View])

runnableExamples:
  import ui
  let view = picker("Size", "example/size", "m",
    option("s", "Small"),
    option("m", "Medium"),
    option("l", "Large"))

runnableExamples:
  import ui
  let view = picker("Size", "example/size", "m",
    option("s", "Small"),
    option("m", "Medium"),
    option("l", "Large")).pickerStyle(segmented)

runnableExamples:
  import ui
  let view = picker("Platform", "example/platform", "web",
    option("web", "Web", systemImage = "globe"),
    option("apple", "Apple", systemImage = "apple.logo")).pickerStyle(segmented)

# One choice in a picker: the value it sets, and what it shows: its label, and a symbol by its SF Symbols name, as
# SwiftUI's Label, which each platform shows as it shows a choice's (a Mac's segmented control its label alone).
primitive option(value: string, label: string, systemImage: Option[string])
