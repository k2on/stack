## .theme(name): the view in a theme, .theme(name), with the name from the model like any prop.
import std/options
import ../swift

proc themeSwift*(name: string, props: seq[(string, string)]): Option[string] =
  if name != "theme": return none(string)
  some(".theme(" & props.prop("name").get("\"\"") & ")")

const themeNameSupport* = staticRead("theme_name.swift")
  ## Themed, .theme and ThemeRoot.
