## .padding(edges, length): SwiftUI's own; edges and a length from the model by name and number (Edge.Set(named:)
## and paddingLength, in padding.swift).
import std/[sequtils, strutils]
import ../swift

proc swift*(props: Props): string =
  let (e, l) = (props.prop("edges", ""), props.prop("length", ""))
  let length = if l == "" or l.allIt(it in Digits): l else: "paddingLength(" & l & ")"
  let edges = if e.startsWith("."): e elif e != "": "Edge.Set(named: " & e & ")"
              elif length.startsWith("paddingLength"): ".all" else: ""  # an optional length comes second
  ".padding(" & [edges, length].filterIt(it != "").join(", ") & ")"
