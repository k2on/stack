## The design of the system font for a view and everything inside it: vstack(...).fontDesign(monospaced). Like
## SwiftUI's .fontDesign it keeps text styles, so text("Docs").font(title) inside is a monospaced title. On the web
## it is the generic family (ui-monospace, ui-serif, ui-rounded, system-ui).
import ../view

propEnum:
  type FontDesign* = enum
    sansSerif, rounded, serif, monospaced

inherited modifier View.fontDesign(design: FontDesign)
