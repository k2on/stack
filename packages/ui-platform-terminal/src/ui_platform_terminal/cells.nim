## A terminal's screen as cells: each a character, its colors and attributes, in a grid of columns and rows, and
## how wide a character is there (a CJK character or an emoji takes two cells, a combining mark none).
import std/unicode

type
  ColorKind* = enum
    terminal  ## the terminal's own color: its foreground or background
    ansi      ## one of its 16 colors, 0 to 15, which its color scheme sets
    indexed   ## one of the 256, 16 to 255: the color cube and the grey ramp
    rgb       ## 0xrrggbb, where the terminal has 24-bit color
  Color* = object
    kind*: ColorKind
    value*: int
  Attr* = enum
    bold, dim, italic, underline, reverse
  Look* = object
    ## How text is drawn: its colors and attributes.
    fg*, bg*: Color
    attrs*: set[Attr]
  Cell* = object
    text*: string  ## one character; "" for the second cell of a wide one
    look*: Look
  Grid* = object
    width*, height*: int
    cells*: seq[Cell]

proc ansiColor*(i: int): Color = Color(kind: ansi, value: i)
proc indexedColor*(i: int): Color = Color(kind: indexed, value: i)

proc newGrid*(width, height: int): Grid =
  result = Grid(width: max(width, 0), height: max(height, 0))
  result.cells = newSeq[Cell](result.width * result.height)
  for c in result.cells.mitems: c.text = " "

proc `[]`*(g: Grid, x, y: int): Cell = g.cells[y * g.width + x]
proc `[]=`*(g: var Grid, x, y: int, c: Cell) = g.cells[y * g.width + x] = c

proc cellWidth*(r: Rune): int =
  ## The cells a character takes: 0 for a combining mark or a control, 2 for a wide one (East Asian wide and full
  ## width, emoji), else 1.
  let c = int(r)
  if c < 32 or c == 0x7f: return 0
  if c < 0x300: return 1
  if c in 0x300 .. 0x36f or c in 0x200b .. 0x200f or c in 0xfe00 .. 0xfe0f: return 0
  if c in 0x1100 .. 0x115f or c in 0x2e80 .. 0x303e or c in 0x3041 .. 0x33ff or c in 0x3400 .. 0x4dbf or
     c in 0x4e00 .. 0x9fff or c in 0xa000 .. 0xa4cf or c in 0xac00 .. 0xd7a3 or c in 0xf900 .. 0xfaff or
     c in 0xfe30 .. 0xfe4f or c in 0xff00 .. 0xff60 or c in 0xffe0 .. 0xffe6 or c in 0x1f300 .. 0x1f64f or
     c in 0x1f900 .. 0x1f9ff or c in 0x20000 .. 0x3fffd: return 2
  1

proc width*(s: string): int =
  ## The cells a line of text takes.
  for r in s.runes: result += cellWidth(r)
