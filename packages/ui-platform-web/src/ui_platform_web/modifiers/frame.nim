## .frame(maxWidth, maxHeight, alignment): a box of its own around the view (see render), as SwiftUI's: a flex
## column that places the view by its alignment. With a max width it takes the width it's given, up to that, and
## with a max height, the height; infinity has no limit. Its sizes are any number, so its rules are made for the
## classes a page uses: frame-w700-leading.
import std/strutils
import ../common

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
  if width != "" and width != "infinity": box.add "max-width: " & rem(parseInt(width))
  if height != "" and height != "infinity": box.add "max-height: " & rem(parseInt(height))
  result = @[("$", box)]
  if width != "":
    result.add (":is(.vstack, .frame, main) > $", @["width: 100%"])
    result.add (".hstack > $", @["flex-grow: 1"])
  if height != "":
    result.add (":is(.vstack, .frame, main) > $", @["flex-grow: 1"])
    result.add (".hstack > $", @["align-self: stretch"])
