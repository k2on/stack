## The router in SwiftUI: how router's primitives are drawn, for ui_platform_apple.
import std/options

proc primitives*(view: string, props: seq[(string, string)], children: string): Option[string] =
  ## link(to, child): a NavigationLink whose value is the path.
  if view != "link": return none(string)
  var to = "\"\""
  for (k, v) in props:
    if k == "to": to = v
  some("NavigationLink(value: " & to & ") {\n" & children & "\n}")
