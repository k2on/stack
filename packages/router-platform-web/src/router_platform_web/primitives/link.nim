## link(to, child) is a button that sets the path shown: here an <a> to the page's file, relative to the page it is
## on, so the site works from any folder, without JavaScript too. Other buttons are drawn as ui_platform_web draws
## them.
import ui, ui_platform_web, router
import ../paths

proc link*(source: string): Rule =
  ## The rule for buttons on the page at source.
  var button: Html
  for r in rules:
    if r.kind == "button": button = r.html
  ("button", proc (view: View, render: Render): string =
    if view.prop("selection") != toProp(location): return button(view, render)
    "<a href=\"" & up(source) & file(view.prop("value")) & "\"" & attributes(view) & ">" & render(view.children[0]) & "</a>")
