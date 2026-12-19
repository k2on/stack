## .frame(maxWidth, maxHeight, alignment): as wide or tall as there's room for, up to the size given, the view in
## it at the alignment, centered unless it says: fillMaxWidth, widthIn and wrapContentWidth, and the same for the
## height, or fillMaxSize and wrapContentSize for both.
import std/strutils
import ../kotlin

proc kotlin*(props: Props): Applied =
  let (w, h, a) = (props.prop("maxWidth", ""), props.prop("maxHeight", ""), props.prop("alignment", ""))
  var calls: seq[string]
  if w != "" and not w.isInfinity: calls.add "widthIn(max = " & dp(w) & ")"
  if h != "" and not h.isInfinity: calls.add "heightIn(max = " & dp(h) & ")"
  if w != "" and h != "":
    calls.add "fillMaxSize()"
    calls.add "wrapContentSize(" & (if a in ["", ".center"]: "" else: alignment(a)) & ")"
  elif w != "":
    calls.add "fillMaxWidth()"
    calls.add "wrapContentWidth(" & (if horizontal(a) == "Alignment.CenterHorizontally": "" else: horizontal(a)) & ")"
  elif h != "":
    calls.add "fillMaxHeight()"
    calls.add "wrapContentHeight(" & (if vertical(a) == "Alignment.CenterVertically": "" else: vertical(a)) & ")"
  if calls.len == 0: nothing else: modifier(calls.join("."))
