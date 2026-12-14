import data, router, ui
import ../routes

# The docs' themes, and which one is in use: app state, in the data like the path.
const mono* = Theme(name: "mono", design: some(monospaced))
const themes* = switchable(default = standard, options = [mono])

const chosenTheme* = attribute[string]("docs/theme")
  ## The theme's name, or "" for the default. The picker in the header sets it.

proc selectedTheme*(db: Db): string = db.latest(chosenTheme, "")

proc layout*(db: Db, page: View): View =
  ## Every page: the header, then the sidebar beside the page, in the theme the data names.
  vstack(
    hstack(link(Route.index, text("Stack")),
           spacer(),
           picker("Theme", chosenTheme, db.latest(chosenTheme, "standard"), option("standard", "Standard"), option("mono", "Mono"))),
    hstack(
      vstack(
        link(Route.text, text("Text")),
        link(Route.vstack, text("VStack")),
        link(Route.hstack, text("HStack"))),
      page)
  ).theme(selectedTheme(db))
