## codeBlock(code, language): a Text of the code, monospaced, colored by the core's highlighter (highlighted, in
## code_block.kt).
import ../kotlin

proc kotlin*(v: ComposeView): string =
  call("Text", ["highlighted(" & v.props.prop("code") & ", " & v.props.prop("language") & ")",
                arg("modifier", v.modifier), "fontFamily = FontFamily.Monospace",
                "style = MaterialTheme.typography.bodyMedium"])
