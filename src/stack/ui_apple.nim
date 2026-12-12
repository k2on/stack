## Renders views as SwiftUI source.
import std/[options, strutils]
import ui

proc swiftString*(s: string): string =
  ## A Swift string literal.
  result = "\""
  for c in s:
    case c
    of '\\': result.add "\\\\"
    of '"': result.add "\\\""
    of '\n': result.add "\\n"
    of '\r': result.add "\\r"
    of '\t': result.add "\\t"
    of '\0': result.add "\\0"
    of '\1'..'\8', '\11', '\12', '\14'..'\31', '\127': result.add "\\u{" & toHex(ord(c), 2) & "}"
    else: result.add c
  result.add "\""

proc primitives*(view: View, render: Render): Option[string] =
  proc children(): string =
    var parts: seq[string]
    for c in view.children: parts.add render(c)
    parts.join("\n")
  case view.kind
  of "text": some("Text(" & swiftString(view.prop("value")) & ")")
  of "vstack": some("VStack {\n" & children() & "\n}")
  of "hstack": some("HStack {\n" & children() & "\n}")
  else: none(string)

proc swiftui*(view: View): string = render([Rule(primitives)], view)
