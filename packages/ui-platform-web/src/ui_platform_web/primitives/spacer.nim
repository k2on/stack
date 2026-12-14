## spacer(): an empty flex item that takes the stack's free space.
import ../common

proc css*(): Css = @[("", @["flex: 1"])]
