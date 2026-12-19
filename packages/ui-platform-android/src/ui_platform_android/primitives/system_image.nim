## systemImage(systemName, label): an Icon of the symbol, by its SF Symbols name (systemImage, in
## system_image.kt, draws Material's symbol of the same thing), with the label as what TalkBack reads.
import ../kotlin

proc kotlin*(v: ComposeView): string =
  call("Icon", ["systemImage(" & v.props.prop("systemName") & ")",
                "contentDescription = " & (if v.props.given("label"): v.props.prop("label") else: "null"),
                arg("modifier", v.modifier), arg("tint", v.env.get("color"))])

const takes* = @["color"]
