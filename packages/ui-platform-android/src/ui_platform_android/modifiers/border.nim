## .border(edges): Modifier.border, a hairline in Material's outline variant color around the view, or on the edges
## given, Modifier.edgeBorder (border.kt).
import std/strutils
import ../kotlin

proc kotlin*(props: Props): Applied =
  let edges = props.prop("edges", "")
  if edges == "": modifier("border(Dp.Hairline, MaterialTheme.colorScheme.outlineVariant)")
  elif edges.literal == "": modifier(fromModel(edges, "a border's edges"))
  else: modifier("edgeBorder(Edges." & edges.literal.capitalizeAscii & ")")
