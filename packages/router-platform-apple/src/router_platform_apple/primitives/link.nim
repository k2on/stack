## link(to, child): a button that sets the path shown to `to` (router's navigate), in the accent color, so the page
## shown is the core's, as on the web.
import router, ui_platform_apple

proc swift*(props: Props, children: string): string =
  primitiveSwift("button", @[("selection", swiftString(toProp(location))), ("value", props.prop("to"))], children) &
    "\n" & modifierSwift("foregroundStyle", @[("color", ".accent")])
