## spacer(): a Spacer.
import std/options

proc spacerSwift*(view: string, props: seq[(string, string)], children: string): Option[string] =
  if view != "spacer": return none(string)
  some("Spacer()")
