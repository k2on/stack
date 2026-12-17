## .clipped(): overflow hidden.
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss = @[("$", @["overflow: hidden"])]
