## link(to, child): a NavigationLink whose value is the path.
import std/options
import ui_platform_apple

proc linkSwift*(view: string, props: seq[(string, string)], children: string): Option[string] =
  if view != "link": return none(string)
  some("NavigationLink(value: " & props.prop("to").get("\"\"") & ") {\n" & children & "\n}")
