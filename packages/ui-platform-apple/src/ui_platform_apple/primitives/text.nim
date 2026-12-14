## text(value): Text(verbatim:), so the value shows as it is.
import std/options
import ../swift

proc textSwift*(view: string, props: seq[(string, string)], children: string): Option[string] =
  if view != "text": return none(string)
  some("Text(verbatim: " & props.prop("value").get("\"\"") & ")")
