## link(to, child): an <a> to the page's file, relative to the page it is on, so the site works from any folder.
import ui, ui_platform_web
import ../paths

proc link*(source: string): Rule =
  ## The rule for links on the page at source.
  ("link", proc (view: View, render: Render): string =
    "<a href=\"" & up(source) & file(view.prop("to")) & "\"" & attributes(view) & ">" & render(view.children[0]) & "</a>")
