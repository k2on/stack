## link(to, child): an <a> to the page's file, relative to the page it is on, so the site works from any folder,
## without JavaScript too; the one to the page shown is aria-current. A link is a button that sets the path shown,
## so this draws buttons: others as ui_platform_web does.
import data, ui, ui_platform_web, router
import ../paths

proc html*(source: string, db: Db): Rule =
  ## The rule for buttons on the page at source.
  var button: Html
  for r in rules:
    if r.kind == "button": button = r.html
  ("button", Html(proc (view: View, render: Render): string =
    if view.prop("selection") != toProp(location): return button(view, render)
    let current = if view.prop("value") == source: " aria-current=\"page\"" else: ""
    "<a href=\"" & up(source) & file(view.prop("value")) & "\"" & attributes(view) & current & ">" &
      render(view.children[0]) & "</a>"))
