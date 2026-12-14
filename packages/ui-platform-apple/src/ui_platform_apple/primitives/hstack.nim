## hstack(children): an HStack.
import std/options

proc hstackSwift*(view: string, props: seq[(string, string)], children: string): Option[string] =
  if view != "hstack": return none(string)
  some("HStack {\n" & children & "\n}")
