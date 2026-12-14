## .theme(name): the view in a theme, .stackTheme(name), with the name from the model like any prop.
import std/options
import ../swift

proc themeSwift*(name: string, props: seq[(string, string)]): Option[string] =
  if name != "theme": return none(string)
  some(".stackTheme(" & props.prop("name").get("\"\"") & ")")

const themeNameSupport* = staticRead("theme_name.swift")
  ## StackThemed, .stackTheme and StackThemeRoot.
