import data, router, ui
import ../routes

# The docs' themes, and which one is in use: app state, in the data like the path.
const terminal* = Theme(name: "terminal", design: monospaced,
                        light: Palette(primary: "#1a7f37"), dark: darkPalette(primary = "#3fb950"))
const themes* = switchable(default = standard, options = [terminal])

const theme* = attribute[string]("docs/theme")
  ## The theme's name, or "" for the default.

proc selectTheme*(name: string): Msg = theme.msg(name)
  ## The message to switch theme, as navigate is the message to switch page.

proc selectedTheme*(db: Db): string = db.latest(theme, "")

when defined(js):
  import router_platform_web, ui_platform_web
  # Show the theme the data names; for now, switch from the console: selectTheme("terminal").
  subscribe(proc (db: Db) = showTheme(selectedTheme(db)))
  proc select(name: cstring) = dispatch(selectTheme($name))
  {.emit: "globalThis.selectTheme = `select`;".}

proc page*(): View =
  vstack(
    hstack(link(Route.index, text("Stack")), text("Select theme")),
    vstack(
      link(Route.text, text("Text")),
      link(Route.vstack, text("VStack")),
      link(Route.hstack, text("HStack")))
  )
