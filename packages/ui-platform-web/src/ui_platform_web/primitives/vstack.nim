## vstack(children): a flex column. As in SwiftUI, a child is as wide as its content, so a button or picker doesn't
## fill the page, except a row with a spacer in it, which takes the width so the spacer has room to grow.
import ../common

proc css*(): Css = @[("", @["display: flex", "flex-direction: column", "align-items: flex-start"]),
                     (" > .hstack:has(> .spacer)", @["align-self: stretch"])]
