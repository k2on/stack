## How toggles inside a view look, as SwiftUI's .toggleStyle: the platform's usual toggle, or a button, its label
## inside, that shows when it's on.
import ../view

propEnum:
  type ToggleStyle* = enum
    automatic, button

inherited modifier View.toggleStyle(style: ToggleStyle)
