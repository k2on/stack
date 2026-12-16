## .navigationTitle(title): the title of what the window shows, as SwiftUI's: in a Mac's title bar, or atop an
## iPhone's navigation bar. The innermost one wins, so a page names itself inside the layout around it. On the web,
## it is the page's title, and a toolbar around it shows it too.
import ../view

modifier View.navigationTitle(title: string)
