## .navigationTitle(title): the title of what the window shows, as SwiftUI's: in a Mac's title bar, or atop an
## iPhone's navigation bar. The innermost one wins, so a page names itself inside the layout around it. On the web,
## it is the page's title, and a toolbar around it shows it too.
import std/options
import ../view

modifier View.navigationTitle(title: string)
fills navigationTitle, "title"

proc navigationTitle*(view: View): string =
  ## The title the view gives what the window shows (see placed), or "".
  let m = view.placed("title")
  if m.isSome: m.get.textOf("title") else: ""
