## spacer(): an empty flex item that takes the stack's free space, and at least 0.5rem, as SwiftUI's Spacer.
import ../common

proc css*(): Css = @[("", @["flex: 1", "min-width: 0.5rem", "min-height: 0.5rem"])]
