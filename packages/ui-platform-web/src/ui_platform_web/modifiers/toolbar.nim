## .toolbar(items...): a bar above the view with the title of what it shows (navigationTitle) at the leading end
## and the items at the trailing end, the two taking the room they're given, as a Mac's title bar and window do
## (see render).
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss =
  @[("$", @["display: flex", "flex-direction: column", "align-self: stretch", "flex-grow: 1",
            "box-sizing: border-box"]),
    ("$ > .toolbarItems", @["display: flex", "justify-content: flex-end", "align-items: center", "gap: 0.5rem",
                            "padding: 0.5rem 1rem"]),
    ("$ > .toolbarItems > .navigationTitle", @["margin-right: auto", "font-weight: 600"])]
