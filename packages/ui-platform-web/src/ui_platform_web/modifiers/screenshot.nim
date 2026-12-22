## .screenshot(name): as .accessibilityIdentifier(name), the class accessibilityIdentifier-<name>, which
## platform_web's browser finds the view to take its screenshot by; with no name, a screenshot of the whole window,
## no class: an annotation for the screenshot package alone.
import ui
import ../base

proc class*(m: Modifier): string =
  if m.textOf("name") == "": "" else: "accessibilityIdentifier-" & m.textOf("name")

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss = @[]
