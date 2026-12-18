## .labelsHidden(): a control's label only for a screen reader, which still names the control by it.
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss = @[("$ > span", @["position: absolute", "width: 1px", "height: 1px",
                                                          "overflow: hidden", "clip-path: inset(50%)",
                                                          "white-space: nowrap"])]
