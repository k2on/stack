import data, router, ui
import ../routes

# The docs' themes, and which one is in use: app state, in the data like the path.
const mono* = Theme(name: "mono", design: some(monospaced))
const themes* = switchable(default = standard, options = [mono])

const chosenTheme* = attribute[string]("docs/theme")
  ## The theme's name, or "" for the default. The picker below sets it.

proc selectTheme*(name: string): Msg = chosenTheme.msg(name)
  ## The message to switch theme, as navigate is the message to switch page.

proc selectedTheme*(db: Db): string = db.latest(chosenTheme, "")

proc layout*(db: Db, page: View): View = page.theme(selectedTheme(db))
  ## Every page, in the theme the data names.

proc page*(db: Db): View =
  vstack(
    hstack(link(Route.index, text("Stack")),
           spacer(),
           picker("Theme", chosenTheme, db.latest(chosenTheme, "standard"), option("standard", "Standard"), option("mono", "Mono"))),
    vstack(
      link(Route.text, text("Text")),
      link(Route.vstack, text("VStack")),
      link(Route.hstack, text("HStack")))
  )
