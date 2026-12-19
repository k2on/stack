## .navigationTitle(title): no class of its own; a toolbar around the view shows it, and router_platform_web makes
## it the page's <title> (see base's navigationTitle).
import ui
import ../base

proc class*(m: Modifier): string = ""
  ## None: its title is any text, which the toolbar around it shows.

proc css*(): Css = @[]
