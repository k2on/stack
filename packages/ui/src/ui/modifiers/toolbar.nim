## .toolbar(items...): views in the window's toolbar while the view is shown, as SwiftUI's .toolbar, each item a
## ToolbarItem (on a Mac, at the trailing end of the title bar). It fills the place "toolbar" (see placed), which
## a split view's column draws as its bar; on the web, outside one, a bar above the view.
import ../view

modifier View.toolbar(items: varargs[View])
fills toolbar, "toolbar"
