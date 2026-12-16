## .toolbar(items...): a bar of the items, at the trailing end, above the view, the two taking the room they're
## given, as a window's toolbar and content do (see render).
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss =
  @[("$", @["display: flex", "flex-direction: column", "align-self: stretch", "flex-grow: 1",
            "box-sizing: border-box"]),
    ("$ > .toolbarItems", @["display: flex", "justify-content: flex-end", "align-items: center", "gap: 0.5rem",
                            "padding: 0.5rem 1rem"])]
