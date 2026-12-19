## .pickerStyle(style): its class; the picker draws a segmented one, and tabs, as radio buttons (see
## primitives/picker). Tabs are as shadcn's: each option's icon and label, the radio itself hidden, in the
## secondary color, the chosen one's in the text's and underlined, a line under them all; scrolling sideways, with
## no scroll bar, where they're wider than their room (a phone's).
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss =
  if value != "tabs": return @[]
  @[("$", @["min-width: 0", "max-width: 100%"]),
    ("$ [role=radiogroup]", @["display: flex", "gap: 1.25em", "overflow-x: auto", "scrollbar-width: none",
                               "box-shadow: inset 0 -1px 0 var(--separator, " &
                               "light-dark(rgba(60, 60, 67, 0.29), rgba(84, 84, 88, 0.6)))"]),
    ("$ [role=radiogroup] label", @["display: inline-flex", "flex: none", "white-space: nowrap",
                                    "align-items: center", "gap: 0.4em",
                                    "padding-block: 0.4em 0.5em", "color: var(--secondary, GrayText)",
                                    "border-bottom: 2px solid transparent", "cursor: pointer"]),
    ("$ [role=radiogroup] label:has(:checked)", @["color: inherit", "border-bottom-color: currentColor"]),
    ("$ [role=radiogroup] input", @["position: absolute", "opacity: 0", "pointer-events: none"]),
    ("$ [role=radiogroup] label:has(:focus-visible)", @["outline: 2px solid Highlight", "outline-offset: 2px"])]
