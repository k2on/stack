## What a terminal is sent: the escape sequences that set it up for an app (the alternate screen, the mouse) and
## put it back, and a grid as the changes from the one drawn before it. The same bytes go to a real terminal and
## to xterm.js in a browser.
import cells

type ColorDepth* = enum
  ## The colors a terminal shows: none (NO_COLOR, attributes alone), its 16, the 256, or 24-bit.
  noColor, colors16, colors256, trueColor

const
  esc = "\e["
  enter* = "\e[?1049h" &   # the alternate screen, so the shell's is left as it was
           "\e[?25l" &     # no cursor
           "\e[?1000h\e[?1002h\e[?1003h\e[?1006h" &  # every button, drags and motion, in SGR's encoding
           "\e[?2004h" &   # pastes bracketed
           "\e[?2031h" &   # the color scheme reported as it changes, where a terminal can
           "\e[2J"
  leave* = "\e[?2031l\e[?2004l\e[?1006l\e[?1003l\e[?1002l\e[?1000l\e[0m\e[?25h\e[?1049l"
  askBackground* = "\e]11;?\e\\"
    ## asks the terminal's background color, which it answers as \e]11;rgb:rrrr/gggg/bbbb (see input)

proc windowTitle*(s: string): string = "\e]2;" & s & "\a"
  ## The window's title.

proc copied*(base64: string): string = "\e]52;c;" & base64 & "\a"
  ## Text put on the clipboard (OSC 52), given in base64.

proc sgr(c: Color, background: bool, depth: ColorDepth): string =
  case c.kind
  of terminal: (if background: "49" else: "39")
  of ansi:
    if depth == noColor: (if background: "49" else: "39")
    else: $((if background: 40 else: 30) + (if c.value >= 8: 60 + c.value - 8 else: c.value))
  of indexed:
    if depth < colors256: (if background: "49" else: "39")
    else: (if background: "48;5;" else: "38;5;") & $c.value
  of rgb:
    if depth < trueColor: (if background: "49" else: "39")
    else: (if background: "48;2;" else: "38;2;") & $(c.value shr 16 and 255) & ";" & $(c.value shr 8 and 255) &
          ";" & $(c.value and 255)

proc sgr*(l: Look, depth: ColorDepth): string =
  ## The look's SGR sequence, from a reset.
  result = esc & "0"
  if bold in l.attrs: result.add ";1"
  if dim in l.attrs: result.add ";2"
  if italic in l.attrs: result.add ";3"
  if underline in l.attrs: result.add ";4"
  if reverse in l.attrs: result.add ";7"
  result.add ";" & sgr(l.fg, false, depth) & ";" & sgr(l.bg, true, depth) & "m"

proc moveTo(x, y: int): string = esc & $(y + 1) & ";" & $(x + 1) & "H"

proc diff*(before, after: Grid, depth: ColorDepth): string =
  ## What draws after over before: its changed cells, each run of them after a move to it; all of it if their
  ## sizes differ.
  let whole = before.width != after.width or before.height != after.height
  if whole: result.add esc & "0m" & esc & "2J"
  var look = Look(attrs: {bold, dim, italic, underline, reverse})  # none yet, so the first is set
  for y in 0 ..< after.height:
    var at = -1  # where the cursor is on this row, or -1
    for x in 0 ..< after.width:
      let cell = after[x, y]
      if cell.text == "" or (not whole and cell == before[x, y]): continue
      if at != x: result.add moveTo(x, y)
      if cell.look != look:
        look = cell.look
        result.add sgr(look, depth)
      result.add cell.text
      at = x + (if x + 1 < after.width and after[x + 1, y].text == "": 2 else: 1)
  result.add esc & "0m"
