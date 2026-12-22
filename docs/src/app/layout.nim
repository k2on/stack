import std/strutils
import data, router, ui, app
import ../examples

# Which of the app's themes is in use (see main.nim): app state, in the data like the path.
schema "docs":
  chosenTheme: string  ## the theme's name, or "" for the default; the picker in the header sets it

proc selectedTheme*(db: Db): string = db.latest(chosenTheme, "")

type
  LayoutLink* = object
    ## A row of the sidebar: the page it opens, and its name.
    path*, name*: string
  LayoutTheme* = object
    ## One of the app's themes, as the picker lists it.
    value*, label*: string
  LayoutModel* = object
    window*: bool                 ## whether the page is an example's window, shown alone
    primitives*: seq[LayoutLink]  ## the sidebar's rows: ui's primitives
    router*: seq[LayoutLink]      ## and the router's
    theme*: string                ## the theme the picker shows
    themes*: seq[LayoutTheme]
    selected*: string             ## the theme the page is drawn in, or "" for the default

proc links(group: string): seq[LayoutLink] =
  for p in inGroup(group): result.add LayoutLink(path: p.path, name: p.name)

proc layoutModel*(db: Db): LayoutModel =
  ## The layout as the data has it: the page drawn, and the theme chosen.
  result = LayoutModel(window: drawn(db).startsWith("/window-"), primitives: links("Primitives"),
    router: links("Router"), theme: db.latest(chosenTheme, appThemes().default.name), selected: selectedTheme(db))
  for t in appThemes().all: result.themes.add LayoutTheme(value: t.name, label: t.name.capitalizeAscii)

proc layout*(m: LayoutModel, page: View): View {.component.} =
  ## Every page: a sidebar of the primitives, ui's and the router's, beside the page, with a picker of the app's
  ## themes in the page's toolbar (a column's, as SwiftUI wants it, so iOS shows it in the page's navigation bar), in
  ## the theme the data names. An example's window (app/window_page.nim) is the page alone, as the window's whole view.
  vstack(
    if m.window:
      page
    else:
      splitView(
        sidebar(link("/", text("Overview")),
                section("Primitives", for p in m.primitives: link(p.path, text(p.name))),
                section("Router", for p in m.router: link(p.path, text(p.name)))).navigationTitle("Stack"),
        page.frame(maxWidth = 700, alignment = leading)
            .frame(maxWidth = infinity, maxHeight = infinity, alignment = topLeading)
            .toolbar(picker("Theme", chosenTheme, m.theme, for t in m.themes: option(t.value, t.label)))))
  .frame(maxWidth = infinity, maxHeight = infinity)
  .theme(m.selected)
