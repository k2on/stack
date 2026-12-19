## .padding(edges, length): Modifier.padding, on the edges given or all of them, 16 dp unless it says.
import ../kotlin

proc kotlin*(props: Props): Applied =
  let (edges, length) = (props.prop("edges", ""), dp(props.prop("length", "16")))
  if edges == "": return modifier("padding(" & length & ")")
  let side = case edges.literal
    of "leading": "start"
    of "trailing": "end"
    of "": fromModel(edges, "padding's edges")
    else: edges.literal
  modifier("padding(" & side & " = " & length & ")")
