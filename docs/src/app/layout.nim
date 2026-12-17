import std/strutils
import data, router, ui
import ../[routes, examples]

# The docs' themes, and which one is in use: app state, in the data like the path.
const mono* = Theme(name: "mono", design: some(monospaced))
const themes* = switchable(default = standard, options = [mono])

schema "docs":
  chosenTheme: string  ## the theme's name, or "" for the default; the picker in the header sets it

proc selectedTheme*(db: Db): string = db.latest(chosenTheme, "")

proc layout*(db: Db, page: View): View =
  ## Every page: a sidebar of the primitives, ui's and the router's, beside the page, with the theme picker in the
  ## page's toolbar (a column's, as SwiftUI wants it, so iOS shows it in the page's navigation bar), in the theme the
  ## data names. An example's window (app/[window].nim) is the page alone, as the window's whole view.
  vstack(
    if current(db).startsWith("/window-"):
      page
    else:
      splitView(
        sidebar(link("/", text("Overview")),
                section("Primitives", for p in inGroup("Primitives"): link(p.path, text(p.name))),
                section("Router", for p in inGroup("Router"): link(p.path, text(p.name)))).navigationTitle("Stack"),
        page.frame(maxWidth = 700, alignment = leading)
            .frame(maxWidth = infinity, maxHeight = infinity, alignment = topLeading)
            .toolbar(picker("Theme", chosenTheme, db.latest(chosenTheme, "standard"), option("standard", "Standard"),
                            option("mono", "Mono")))))
  .frame(maxWidth = infinity, maxHeight = infinity)
  .theme(selectedTheme(db))
