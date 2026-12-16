## .buttonStyle(style), inherited: borderless buttons (and links) show only their label. The rule has no weight
## (:where), so the view's own modifiers, its foreground style, still apply.
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss =
  if value == "borderless":
    @[(":where(button$, a$, $ button, $ a)", @["all: unset", "cursor: pointer"])]
  else: @[]
