## .frame(maxWidth, maxHeight, alignment): a box of its own around the view (its `box`), as SwiftUI's: a flex
## column that places the view by its alignment. With a max width it is that wide when there's room, and with a
## max height that high; with infinity, it takes all the room there is. Its sizes are any number, so its rules are made for the
## classes a page uses: frame-w700-leading.
import std/strutils
import ui
import ../base

proc class*(m: Modifier): string =
  ## frame and its values, each saying which it is, as either size may be left out: frame-w700-leading,
  ## frame-winfinity-hinfinity-topLeading.
  result = "frame"
  for (k, v) in m.props:
    result.add "-" & (if k == "maxWidth": "w" elif k == "maxHeight": "h" else: "") & $v

proc box*(m: Modifier, inside: View, render: Render): Box =
  ## A div of its own, around the view with the modifiers before the frame.
  (@["frame"], "")

proc css*(): Css = @[]

proc cssFor*(value: string): ClassCss =
  var (width, height, alignment) = ("", "", "center")
  for part in value.split('-'):
    if part.len > 1 and part[0] == 'w' and part[1] in Digits + {'i'}: width = part[1 .. ^1]
    elif part.len > 1 and part[0] == 'h' and part[1] in Digits + {'i'}: height = part[1 .. ^1]
    elif part != "": alignment = part
  let lower = alignment.toLowerAscii
  let across = if lower.endsWith("leading"): "flex-start" elif lower.endsWith("trailing"): "flex-end" else: "center"
  let down = if lower.startsWith("top"): "flex-start" elif lower.startsWith("bottom"): "flex-end" else: "center"
  var box = @["display: flex", "flex-direction: column", "box-sizing: border-box", "align-items: " & across,
              "justify-content: " & down]
  # a size up to a max is that size when there's room, whatever the view's own (as in SwiftUI); infinity is all
  # the room there is
  if width notin ["", "infinity"]:
    let w = rem(parseInt(width))
    box.add ["width: " & w, "max-width: " & w, "min-width: 0", "flex-shrink: 1"]
  if height notin ["", "infinity"]:
    let h = rem(parseInt(height))
    box.add ["height: " & h, "max-height: " & h, "min-height: 0", "flex-shrink: 1"]
  result = @[("$", box)]
  if width notin ["", "infinity"]: result.add (":is(.vstack, .frame, main) > $", @["max-width: 100%"])
  if width == "infinity":
    result.add (":is(.vstack, .frame, main) > $", @["width: 100%"])
    result.add (".hstack > $", @["flex-grow: 1"])
  if height == "infinity":
    result.add (":is(.vstack, .frame, main) > $", @["flex-grow: 1"])
    result.add (".hstack > $", @["align-self: stretch"])
