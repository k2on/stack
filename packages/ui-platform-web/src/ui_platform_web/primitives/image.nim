## image(source, label): an <img> of the source with the label as its alt text, at its own size, or smaller to fit
## its room: a source named as
## Apple names them, name@2x.png, has that many pixels to a point, which srcset tells the browser. With contentMode
## fill it fills its room, as object-fit cover, the part kept by its alignment (object-position). With dark, a
## <picture> whose dark source the browser shows when the system is dark (prefers-color-scheme), laid out as the
## <img> alone (display: contents).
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

proc srcset(source: string): string =
  let n = density(source)
  escapeAttribute(source) & (if n == "": "" else: " " & n & "x")

proc html*(view: View, render: Render): string =
  ## A source with a density is only in srcset: as src it would be a 1x candidate too, which a 1x screen chooses.
  let source = view.prop("source")
  let at = if density(source) == "": " src=\"" & escapeAttribute(source) & "\"" else: " srcset=\"" & srcset(source) & "\""
  let fill = if view.prop("contentMode") == "fill": " fill fill-" & (if view.prop("alignment") == "": "center" else: view.prop("alignment")) else: ""
  result = "<img" & at & " alt=\"" & escapeAttribute(view.prop("label")) & "\"" & attributes(view, "image" & fill) & ">"
  if view.prop("dark") != "":
    result = "<picture style=\"display: contents\"><source media=\"(prefers-color-scheme: dark)\" srcset=\"" &
             srcset(view.prop("dark")) & "\">" & result & "</picture>"

const positions = [("topLeading", "left top"), ("top", "top"), ("topTrailing", "right top"), ("leading", "left"),
                   ("center", "center"), ("trailing", "right"), ("bottomLeading", "left bottom"), ("bottom", "bottom"),
                   ("bottomTrailing", "right bottom")]

proc css*(): Css =
  result = @[("", @["display: block", "max-width: 100%", "max-height: 100%", "min-height: 0", "height: auto",
                    "object-fit: contain"]),
             (".fill", @["flex: 1 1 auto", "align-self: stretch", "width: 100%", "height: 100%", "max-height: none",
                         "object-fit: cover"])]
  for (alignment, position) in positions: result.add (".fill-" & alignment, @["object-position: " & position])
