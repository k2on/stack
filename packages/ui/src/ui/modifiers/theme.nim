## Which theme a view and everything inside it show, by name: page.theme(selectedTheme(db)). It comes down from the
## app's state like any prop; "" is the default theme. The themes themselves are in ui/theming.
import ../view

modifier View.theme(name: string)
