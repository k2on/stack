## Themes: design tokens (colors and type) that platforms turn into their native styling. A theme carries its
## light and dark colors, and follows the system's light or dark mode live:
##
##   themes()                       # the platform's own look, and nothing to switch to
##   themes(mono)                   # the platform's own, or mono, which the app can switch to at runtime
##   themes(mono, default = brand)  # brand, or mono
##
## Theme(), named unstyled, sets nothing: text, colors and fonts are the platform's own (theme_standard has a
## theme with a font and colors for light and dark on every platform). A theme of your own sets only what it
## changes:
##   const mono = Theme(name: "mono", design: some(monospaced))
##   const brand = Theme(name: "brand", light: Palette(accent: "#1a7f37"), dark: Palette(accent: "#3fb950"))
## and one with no dark mode gives the same palette for both.
##
## Which theme is in use is the app's state: the platform shows the one it names.
##
## Every theme is compiled in, so switching costs no loading. On the web the tokens are CSS variables: light and
## dark switch through prefers-color-scheme and themes through a theme-name class, with no re-render. In
## SwiftUI colors resolve per light or dark mode as they draw, and switching theme rebuilds the root once.
import std/options
import modifiers/[font, font_design, foreground_style]
export options

type
  Palette* = object
    ## Colors as hex, #rrggbb, by role; "" leaves a role the platform's own color.
    primary*: string
    secondary*: string
    accent*: string
    surface*: string
  TypeToken* = object
    ## How a text style looks; anything left out is the platform's default for the style.
    face* = ""      ## a font family, or "" for the system font
    size* = 0       ## in points (px on the web), or 0 for the style's size
    weight* = 0     ## 100 to 900, or 0 for the style's weight
  Theme* = object
    name* = "unstyled"                        ## for switching to it: letters, digits, - and _
    light*: Palette                           ## colors in light mode
    dark*: Palette                            ## colors in dark mode
    design*: Option[FontDesign]               ## the font design for everything, or none for the platform's
    typography*: seq[(TextStyle, TypeToken)]  ## text styles that differ from the platform's
  Themes* = object
    ## The themes an app is built with: the default, and others it can switch to by name.
    default*: Theme
    options*: seq[Theme]

proc themes*(options: varargs[Theme], default = Theme()): Themes =
  ## default, the platform's own look unless it is given, until the app switches to one of the options by name.
  ## All of them are compiled in.
  Themes(default: default, options: @options)

proc all*(themes: Themes): seq[Theme] = @[themes.default] & themes.options

proc adapts*(theme: Theme): bool = theme.light != theme.dark
  ## Whether it changes with light and dark mode.

proc colored*(theme: Theme): bool = theme.light != Palette() or theme.dark != Palette()
  ## Whether it sets any color.

proc followsSystem*(theme: Theme): bool = theme.adapts or theme.light.surface == ""
  ## Whether it is light or dark with the system, rather than always one of them.

proc rgb*(hex: string): int =
  ## A #rrggbb color as 0xrrggbb.
  if hex.len != 7 or hex[0] != '#': raise newException(ValueError, "a color is #rrggbb: " & hex)
  for c in hex[1 .. ^1]:
    result = result * 16 + (case c
      of '0'..'9': ord(c) - ord('0')
      of 'a'..'f': ord(c) - ord('a') + 10
      of 'A'..'F': ord(c) - ord('A') + 10
      else: raise newException(ValueError, "a color is #rrggbb: " & hex))

proc isDark*(theme: Theme): bool =
  ## Whether a theme that doesn't adapt is a dark one, by its surface, so platform controls can match it.
  if theme.light.surface == "": return false
  let c = rgb(theme.light.surface)
  (c shr 16 and 255) * 299 + (c shr 8 and 255) * 587 + (c and 255) * 114 < 128_000

proc check*(themes: Themes) =
  ## Raises ValueError for a theme name that isn't letters, digits, - and _, a repeated name, or a bad color.
  var names: seq[string]
  for t in all(themes):
    if t.name == "" or t.name in names: raise newException(ValueError, "theme names are distinct and not empty: " & t.name)
    for c in t.name:
      if c notin {'a'..'z', 'A'..'Z', '0'..'9', '-', '_'}: raise newException(ValueError, "a theme name is letters, digits, - and _: " & t.name)
    names.add t.name
    for p in [t.light, t.dark]:
      for hex in [p.primary, p.secondary, p.accent, p.surface]:
        if hex != "": discard rgb(hex)

proc typeToken*(theme: Theme, style: TextStyle): TypeToken =
  for (s, t) in theme.typography:
    if s == style: return t

proc colorOf*(p: Palette, role: ColorRole): string =
  case role
  of primary: p.primary
  of secondary: p.secondary
  of accent: p.accent
  of surface: p.surface

