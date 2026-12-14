## vstack(children): a VStack.
import std/options

proc vstackSwift*(view: string, props: seq[(string, string)], children: string): Option[string] =
  if view != "vstack": return none(string)
  some("VStack {\n" & children & "\n}")
