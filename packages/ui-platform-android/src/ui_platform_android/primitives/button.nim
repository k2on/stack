## button(label, selection, value): Material's Button, or with .buttonStyle(borderless) a TextButton. With a
## selection, clicking it sends the core the message setting the selection to the value.
import ../kotlin

proc kotlin*(v: ComposeView): string =
  let selection = v.props.prop("selection", "")
  let action = if selection in ["", "\"\""]: "{}" else: "{ core.set(" & selection & ", " & v.props.prop("value") & ") }"
  let text = v.env.get("buttonStyle") == ".borderless"
  let color = v.env.get("color")
  # a TextButton's content is the accent color already
  let colors = if color == "" or (text and color == colorRole("accent")): ""
               else: (if text: "ButtonDefaults.textButtonColors" else: "ButtonDefaults.buttonColors") &
                     "(contentColor = " & color & ")"
  trailing(call(if text: "TextButton" else: "Button", ["onClick = " & action, arg("modifier", v.modifier),
                                                    arg("colors", colors)]), v.content)

const takes* = @["buttonStyle", "color"]
