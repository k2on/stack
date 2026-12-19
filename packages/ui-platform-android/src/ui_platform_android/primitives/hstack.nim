## hstack(alignment, spacing, children): a Row, its children centered vertically unless it says, as SwiftUI's
## HStack, with the spacing between them, none unless it says.
import ../kotlin

proc kotlin*(v: ComposeView): string =
  let spacing = v.props.prop("spacing", "")
  trailing(call("Row", [arg("modifier", v.modifier),
                     if spacing in ["", "0"]: "" else: "horizontalArrangement = Arrangement.spacedBy(" & dp(spacing) & ")",
                     "verticalAlignment = " & vertical(v.props.prop("alignment", ".center"))]), v.content)
