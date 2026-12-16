## .padding(edges, length): SwiftUI's own, its edges an Edge.Set and its length a CGFloat, as given or from the
## model.
import std/[sequtils, strutils]
import ../swift

proc swift*(props: Props): string =
  ".padding(" & [props.prop("edges", ""), props.prop("length", "")].filterIt(it != "").join(", ") & ")"

const swiftEnum* = (name: "Edges", swift: "Edge.Set", renamed: newSeq[(string, string)]())
