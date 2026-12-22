## codeBlock(code, language): its lines as they are, a line too long for its width cut onto the next, colored by
## ui/highlight with the terminal's own colors: constants green, comments red, the names definitions introduce
## blue, punctuation dim. A right click copies it.
import std/[strutils, unicode]
import ui, ui/highlight
import ../[cells, layout]

type Run = tuple[look: Look, text: string]

proc lines(code, language: string, ctx: Ctx): seq[seq[Run]] =
  ## The code's lines, each its runs, colored.
  result = @[newSeq[Run]()]
  for t in highlight(code, language):
    var look = ctx.look
    case t.kind
    of constant: look.fg = ansiColor(2)
    of comment: look.fg = ansiColor(1)
    of definition: look.fg = ansiColor(if ctx.appearance.dark: 12 else: 4)
    of punctuation: look.attrs.incl dim
    of plain: discard
    var parts = t.text.split('\n')
    for i, part in parts:
      if i > 0: result.add newSeq[Run]()
      if part != "": result[^1].add (look, part)

proc wrapped(lines: seq[seq[Run]], width: int): seq[seq[Run]] =
  ## The lines, each cut into as many as it takes at width; as they are for -1.
  for line in lines:
    if width <= 0:
      result.add line
      continue
    var row: seq[Run]
    var used = 0
    for (look, text) in line:
      var run = ""
      for r in text.runes:
        if used + cellWidth(r) > width:
          if run != "": row.add (look, run)
          result.add row
          (row, run, used) = (newSeq[Run](), "", 0)
        run.add $r
        used += cellWidth(r)
      if run != "": row.add (look, run)
    result.add row

proc node*(view: View, ctx: Ctx, build: Build): Node =
  let code = view.textOf("code")
  let all = lines(code, view.textOf("language"), ctx)
  leaf(proc (o: Offer): Size =
      let shown = wrapped(all, o.w)
      var w = 0
      for line in shown:
        var lw = 0
        for run in line: lw += width(run.text)
        w = max(w, lw)
      (w, shown.len),
    proc (c: var Canvas, r: Rect) =
      for y, line in wrapped(all, r.w):
        var x = r.x
        for (look, text) in line:
          c.put(x, r.y + y, text, look)
          x += width(text)
      discard c.hit(r, Hit(copy: @[("Copy code", code)])))
