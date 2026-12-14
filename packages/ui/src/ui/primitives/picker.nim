## A choice of one value from a list, shown as a dropdown menu, like SwiftUI's Picker with the menu style:
##   picker("Theme", theme, option("standard", "Standard"), option("terminal", "Terminal"))
## selection names what it chooses, e.g. an attribute in the app's data. The platform shows its current value,
## and choosing an option sets it to the option's value.
import ../view

primitive picker(label: string, selection: string, options: varargs[View])

# One choice in a picker: the value it sets, and what it shows.
primitive option(value: string, label: string)
