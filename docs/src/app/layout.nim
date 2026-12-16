import data, router, ui
import ../[routes, examples]

# The docs' themes, and which one is in use: app state, in the data like the path.
const mono* = Theme(name: "mono", design: some(monospaced))
const themes* = switchable(default = standard, options = [mono])

schema "docs":
  chosenTheme: string  ## the theme's name, or "" for the default; the picker in the header sets it

proc selectedTheme*(db: Db): string = db.latest(chosenTheme, "")

proc layout*(db: Db, page: View): View =
  ## Every page: the header, then a sidebar of the primitives beside the page, in the theme the data names, filling
  ## the window from its top leading corner.
  vstack(alignment = leading,
    hstack(link(Route.index, text("Stack")),
           spacer(),
           picker("Theme", chosenTheme, db.latest(chosenTheme, "standard"), option("standard", "Standard"),
                  option("mono", "Mono")).fixedSize()
    ).padding(horizontal),
    splitView(
      sidebar(for p in primitives: link(p.path, text(p.name))),
      page.frame(maxWidth = 700, alignment = leading)
          .frame(maxWidth = infinity, maxHeight = infinity, alignment = topLeading))
  ).frame(maxWidth = infinity, maxHeight = infinity, alignment = topLeading).theme(selectedTheme(db))
