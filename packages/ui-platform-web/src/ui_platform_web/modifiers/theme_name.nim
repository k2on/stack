## .theme(name): data-theme on the view's element, which the themes' stylesheet matches (see themes).
import std/options
import ui
import ../common

proc themeAttribute*(m: Modifier): Option[HtmlAttribute] =
  if m.name == "theme" and m.prop("name") != "": some(("data-theme", m.prop("name"))) else: none(HtmlAttribute)
