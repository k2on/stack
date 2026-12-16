## How buttons inside a view look, as SwiftUI's .buttonStyle: the platform's usual button, or borderless, only its
## label, as a link.
import ../view

propEnum:
  type ButtonStyle* = enum
    automatic, borderless

inherited modifier View.buttonStyle(style: ButtonStyle)
