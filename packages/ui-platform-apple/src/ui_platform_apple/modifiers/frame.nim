## .frame(maxWidth, maxHeight, alignment): SwiftUI's own. Its sizes and alignment are as given or from the model,
## where a size is a CGFloat, infinity too, and an alignment an Alignment.
import std/strutils
import ../swift

proc swift*(props: Props): string =
  proc size(v: string): string = (if v == "infinity": ".infinity" else: v)
  let (w, h, a) = (props.prop("maxWidth", ""), props.prop("maxHeight", ""), props.prop("alignment", ""))
  var args: seq[string]
  if w != "": args.add "maxWidth: " & size(w)
  if h != "": args.add "maxHeight: " & size(h)
  if a notin ["", ".center"]: args.add "alignment: " & a
  if args.len == 0: args.add "maxWidth: nil"
  ".frame(" & args.join(", ") & ")"

const swiftEnum* = (name: "Alignment", swift: "Alignment", renamed: newSeq[(string, string)]())
