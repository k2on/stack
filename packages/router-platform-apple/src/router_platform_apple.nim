## The router in SwiftUI: how router's primitives are drawn, for ui_platform_apple.
import std/options
import ui_platform_apple

proc primitives*(view: string, props: seq[(string, string)], children: string): Option[string] =
  ## link(to, child): a NavigationLink whose value is the path.
  if view != "link": return none(string)
  some("NavigationLink(value: " & props.prop("to").get("\"\"") & ") {\n" & children & "\n}")
