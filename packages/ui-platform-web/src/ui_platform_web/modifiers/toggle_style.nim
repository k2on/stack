## .toggleStyle(style), inherited: a button-style toggle is its label in a button, pressed in while it's on. The
## checkbox stays, hidden, so the keyboard still reaches it and CSS can still follow it (:checked). The rules have no
## weight (:where), so the view's own modifiers still apply.
import ../common

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss =
  if value == "button":
    @[(":where(.toggle$, $ .toggle)", @["padding: 1px 6px", "border: 1px solid ButtonBorder", "border-radius: 4px",
                                         "background: ButtonFace", "color: ButtonText", "cursor: pointer",
                                         "line-height: normal"]),
      (":where(.toggle$, $ .toggle):has(> input:checked)",
        @["background: color-mix(in srgb, ButtonFace, ButtonText 15%)"]),
      (":where(.toggle$, $ .toggle):has(> input:focus-visible)", @["outline: 2px solid Highlight", "outline-offset: 2px"]),
      (":where(.toggle$, $ .toggle) > input", @["position: absolute", "opacity: 0", "width: 1px", "height: 1px",
                                                 "margin: 0"])]
  else: @[]
