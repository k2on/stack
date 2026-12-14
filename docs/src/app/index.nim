import std/options
import data, router, ui
import ../routes

# The docs' themes, and which one is in use: app state, in the data like the path.
const terminal* = Theme(name: "terminal", design: monospaced,
                        light: Palette(primary: "#1a7f37"), dark: darkPalette(primary = "#3fb950"))
const themes* = switchable(default = standard, options = [terminal])

proc selectTheme*(db: Db, name: string): Db =
  ## Switches to the theme with this name; "" is the default.
  db.transact([datom(0, "docs/theme", value(name))])

proc selectedTheme*(db: Db): string =
  ## The theme's name, or "" for the default.
  let v = db.get(0, "docs/theme")
  if v.isSome and v.get.kind == vkStr: v.get.s else: ""

proc page*(): View =
  vstack(
    link(Route.text, text("Text")),
    link(Route.vstack, text("VStack")),
    link(Route.hstack, text("HStack")))
