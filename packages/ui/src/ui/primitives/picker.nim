## A choice of one value from a list, shown as a dropdown menu, like SwiftUI's Picker with the menu style:
##   picker("Theme", theme, selectedTheme(db), option("standard", "Standard"), option("terminal", "Terminal"))
## It shows `value`, which comes down from the app's state like any other prop. `selection` names what choosing
## an option sets, e.g. an attribute in the app's data: the platform sends the app that message, and the app's
## new state comes back down as the value.
import ../view

primitive picker(label: string, selection: string, value: string, options: varargs[View])

# One choice in a picker: the value it sets, and what it shows.
primitive option(value: string, label: string)
