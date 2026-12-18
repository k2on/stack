## The standard theme: the system's sans-serif font, and colors for light and dark mode that follow the system's
## appearance, the same as Apple's own (label, secondary label, the system blue, the window's background). So on
## Apple an app looks as it would anyway, and on the web it has the same font and colors, and a dark mode, which a
## browser's defaults don't give a page. And mono, the same in the system's monospaced font.
##
##   from theme_standard import standard, mono
##   app("Name").with(router(), themes(mono, default = standard), ...)
import std/options
import ui

const
  light = Palette(primary: "#000000", secondary: "#6e6e73", accent: "#007aff", surface: "#ffffff")
  dark = Palette(primary: "#ffffff", secondary: "#98989f", accent: "#0a84ff", surface: "#1c1c1e")

const standard* = Theme(name: "standard", light: light, dark: dark, design: some(sansSerif))
  ## The system's sans-serif font (system-ui on the web), in light and dark.

const mono* = Theme(name: "mono", light: light, dark: dark, design: some(monospaced))
  ## The standard theme in the system's monospaced font.
