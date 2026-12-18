## .screenshot(name): as .accessibilityIdentifier(name), the class accessibilityIdentifier-<name>, which
## platform_web's browser finds the view to take its screenshot by; with no name, a screenshot of the whole window,
## no class: an annotation for the screenshot package alone (see common's class).
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss = @[]
