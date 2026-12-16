## .frame(maxWidth): SwiftUI's own; a width from the model by number (points, in padding.swift).
import std/[sequtils, strutils]
import ../swift

proc swift*(props: Props): string =
  let w = props.prop("maxWidth", "")
  if w == "": ".frame(maxWidth: nil)" elif w.allIt(it in Digits): ".frame(maxWidth: " & w & ")" else: ".frame(maxWidth: points(" & w & "))"
