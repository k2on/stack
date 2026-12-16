## .fixedSize(): the view keeps to its content's size, so a picker doesn't take a row's spare room.
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss = @[("$", @["flex: none", "align-self: auto"]), ("$ select", @["flex: none"])]
