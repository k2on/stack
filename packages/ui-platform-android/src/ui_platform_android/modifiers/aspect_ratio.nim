## .aspectRatio(width, height): Modifier.aspectRatio, the width over the height.
import ../kotlin

proc kotlin*(props: Props): Applied =
  let (w, h) = (props.prop("width"), props.prop("height"))
  modifier("aspectRatio(" & (if h == "1": w & "f" else: w & "f / " & h & "f") & ")")
