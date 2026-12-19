## text(value): a Text, in the style, color and font family its modifiers give it, as its own parameters.
import ../kotlin

proc kotlin*(v: ComposeView): string =
  call("Text", [v.props.prop("value"), arg("modifier", v.modifier), arg("color", v.env.get("color")),
                arg("fontFamily", v.env.get("fontFamily")), arg("style", v.env.get("style"))])

const takes* = @["style", "color", "fontFamily"]
