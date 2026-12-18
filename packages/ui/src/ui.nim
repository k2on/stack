## Views as data, components, and themes: primitives and modifiers are one file each in ui/primitives and
## ui/modifiers, and come in with the folder.
import ui/[view, component, folders, theming]
export view, component, folders, theming

importFolder("ui/primitives", exported = true)
importFolder("ui/modifiers", exported = true)
