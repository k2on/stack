## vstack(alignment, spacing, children): a Column, its children centered unless it says, as SwiftUI's VStack, with
## the spacing between them, none unless it says.
import ../kotlin

proc kotlin*(v: ComposeView): string =
  let spacing = v.props.prop("spacing", "")
  trailing(call("Column", [arg("modifier", v.modifier),
                        if spacing in ["", "0"]: "" else: "verticalArrangement = Arrangement.spacedBy(" & dp(spacing) & ")",
                        "horizontalAlignment = " & horizontal(v.props.prop("alignment", ".center"))]), v.content)
