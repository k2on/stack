## .clipped(): overflow hidden.
import ../base

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss = @[("$", @["overflow: hidden"])]
