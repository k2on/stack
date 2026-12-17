## image(source, label): an <img> of the source with the label as its alt text, at its own size, or smaller to fit
## its room: a source named as
## Apple names them, name@2x.png, has that many pixels to a point, which srcset tells the browser.
import std/strutils
import ui
import ../common

proc density(source: string): string =
  ## The pixels to a point the source's name gives, "2" for name@2x.png, or "".
  let at = source.rfind('@')
  let dot = source.rfind('.')
  if at < 0 or dot < at + 3 or source[dot - 1] != 'x': return ""
  result = source[at + 1 ..< dot - 1]
  if not result.allCharsInSet(Digits): result = ""

proc html*(view: View, render: Render): string =
  ## A source with a density is only in srcset: as src it would be a 1x candidate too, which a 1x screen chooses.
  let source = view.prop("source")
  let n = density(source)
  let at = if n == "": " src=\"" & escapeAttribute(source) & "\"" else: " srcset=\"" & escapeAttribute(source) & " " & n & "x\""
  "<img" & at & " alt=\"" & escapeAttribute(view.prop("label")) & "\"" & attributes(view, "image") & ">"

proc css*(): Css = @[("", @["display: block", "max-width: 100%", "max-height: 100%", "min-height: 0", "height: auto",
                         "object-fit: contain"])]
