## link(to, child): an <a> to the page's file, relative to the page it is on, so the site works from any folder.
import std/options
import ui, ui_platform_web
import ../paths

proc linkHtml*(source: string): Rule =
  ## The rule for links on the page at source.
  result = proc (view: View, render: Render): Option[string] =
    if view.kind != "link": return none(string)
    some("<a href=\"" & up(source) & file(view.prop("to")) & "\"" & attributes(view) & ">" & render(view.children[0]) & "</a>")
