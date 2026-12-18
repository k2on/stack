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
    style("section.header", Style(foreground: some(paint(secondary)), size: some(11.0), weight: some(600),
                                  padding: some(insets(0, 8)))),
    style("toolbar", Style(height: some(52.0), background: some(paint(bar)), border: some(paint(separator)),
                           borders: {bottom},
                           padding: some(insets(0, 16)))),
    style("toolbar.title", Style(size: some(15.0), weight: some(700))),
    style("split_view", Style(duration: some(0.25), curve: some(ease)))]
    ## A Mac window's parts, in points

  # an iPhone's, measured from its grouped list: a grey background, its rows raised on cards
  # (a page's background white, or black in dark; the list's, under its cards, grey)
  # (its bars a material once scrolled under: a translucent, blurred bar color)
  phoneLight = Palette(secondarySurface: "#f2f2f7", raised: "#ffffff", separator: "#dcdcdd", bar: "#f9f9fb")
  phoneDark = Palette(surface: "#000000", secondarySurface: "#000000", raised: "#1c1c1e", separator: "#38383a",
                      bar: "#1b1b1c")

  phone = @[
    style("sidebar", Style(background: some(paint(secondarySurface)), padding: some((0.0, 20.0, 20.0, 20.0)))),
    style("sidebar.title", Style(size: some(34.0), weight: some(700), padding: some((8.0, 20.0, 8.0, 20.0)))),
    style("list.group", Style(background: some(paint(raised)), radius: some(10.0))),
    style("list.separator", Style(background: some(paint(separator)), height: some(0.5),
                                  padding: some((0.0, 20.0, 0.0, 0.0)))),
    style("sidebar.row", Style(foreground: some(paint(primary)), padding: some((0.0, 20.0, 0.0, 20.0)),
                               height: some(44.0), size: some(17.0), weight: some(400))),
    # a phone's list shows no selection
    style("sidebar.row", Style(weight: some(400)), selected),
    style("sidebar.row.accessory", Style(foreground: some(paint(secondary, 0.6)), width: some(7.0))),
    style("section.header", Style(foreground: some(paint(secondary)), size: some(13.0), weight: some(400),
                                  uppercase: some(true), padding: some((24.0, 20.0, 6.0, 20.0)))),
    style("split_view", Style(duration: some(0.35), curve: some(ease))),
    # a navigation bar: nothing of its own at the top of its list or page, a material with a hairline once they're
    # scrolled under it
    style("toolbar", Style(height: some(44.0), padding: some(insets(0, 16)))),
    style("toolbar", Style(background: some(paint(bar, 0.85)), blur: some(20.0), border: some(paint(separator)),
                           borderWidth: some(0.5), borders: {bottom}), scrolled)]
    ## An iPhone's list, in points

const standard* = Theme(name: "standard", light: light, dark: dark, design: some(sansSerif), styles: mac,
                        compact: Variant(light: phoneLight, dark: phoneDark, styles: phone))
  ## The system's sans-serif font (system-ui on the web), in light and dark, with a Mac window's look, and an
  ## iPhone's in a compact window.

const mono* = Theme(name: "mono", light: light, dark: dark, design: some(monospaced), styles: mac,
                    compact: Variant(light: phoneLight, dark: phoneDark, styles: phone))
  ## The standard theme in the system's monospaced font.
