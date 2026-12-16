## .frame(maxWidth, maxHeight, alignment): SwiftUI's own; sizes from the model by number (points, in padding.swift,
## which reads "infinity" too) and an alignment by name (Alignment(named:), in frame.swift).
import std/strutils
import ../swift

proc swift*(props: Props): string =
  proc size(v: string): string =
    if v == "infinity": ".infinity" elif v.allCharsInSet(Digits): v else: "points(" & v & ")"
  let (w, h, a) = (props.prop("maxWidth", ""), props.prop("maxHeight", ""), props.prop("alignment", ""))
  var args: seq[string]
  if w != "": args.add "maxWidth: " & size(w)
  if h != "": args.add "maxHeight: " & size(h)
  if a.startsWith("."):
    if a != ".center": args.add "alignment: " & a
  elif a != "": args.add "alignment: Alignment(named: " & a & ")"
  if args.len == 0: args.add "maxWidth: nil"
  ".frame(" & args.join(", ") & ")"
