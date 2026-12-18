## The standard theme: the system's sans-serif font, colors for light and dark mode that follow the system's
## appearance, the same as Apple's own (label, secondary label, the system blue, the window's background, the
## separator, a sidebar's background, an unfocused selection, a toolbar's), and the look of a Mac window's parts, for platforms
## that draw their views themselves (the web): a sidebar of compact rows on a quieter background, the row of the
## page shown in a rounded selection, small headers, a toolbar a Mac's height with a line under it. So on Apple an
## app looks as it would anyway, and elsewhere as it would on a Mac. And mono, the same in the system's monospaced
## font.
##
##   from theme_standard import standard, mono
##   app("Name").with(router(), themes(mono, default = standard), ...)
import std/options
import ui

const
  # a Mac's, measured from its windows on a neutral wallpaper (a sidebar's and a toolbar's take on its tint)
  light = Palette(primary: "#000000", secondary: "#6e6e73", accent: "#007aff", surface: "#ffffff",
                  separator: "#d9d9d9", secondarySurface: "#e8e9e9", selection: "#d1d1d1", bar: "#fcfcfc")
  dark = Palette(primary: "#ffffff", secondary: "#98989f", accent: "#0a84ff", surface: "#1c1c1e",
                 separator: "#000000", secondarySurface: "#4e4e4e", selection: "#676767", bar: "#3f3f3f")

  mac = @[
    style("sidebar", Style(background: some(paint(secondarySurface)), border: some(paint(separator)),
                           borders: {trailing}, padding: some(insets(0, 10)), width: some(200.0))),
    style("sidebar.row", Style(foreground: some(paint(primary)), radius: some(6.0), padding: some(insets(4, 8)),
                               height: some(28.0), size: some(13.0), weight: some(400))),
    style("sidebar.row", Style(background: some(paint(selection))), selected),
    style("sidebar.row", Style(background: some(paint(selection, 0.5))), hovered),
    style("section.header", Style(foreground: some(paint(secondary)), size: some(11.0), weight: some(600),
                                  padding: some(insets(0, 8)))),
    style("toolbar", Style(height: some(52.0), background: some(paint(bar)), border: some(paint(separator)),
                           borders: {bottom},
                           padding: some(insets(0, 16)))),
    style("toolbar.title", Style(size: some(15.0), weight: some(700)))]
    ## A Mac window's parts, in points

const standard* = Theme(name: "standard", light: light, dark: dark, design: some(sansSerif), styles: mac)
  ## The system's sans-serif font (system-ui on the web), in light and dark, with a Mac window's look.

const mono* = Theme(name: "mono", light: light, dark: dark, design: some(monospaced), styles: mac)
  ## The standard theme in the system's monospaced font.
