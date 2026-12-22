## Themes: what a design is made of, which platforms turn into their native styling. A theme is three things that
## change for different reasons:
##   tokens     its values: colors for light and dark mode, the font design, text styles. What a designer edits;
##              every platform takes them (CSS variables, SwiftUI's environment, Compose's theme).
##   styles     how its parts look, a platform that draws its views itself (the web, a terminal) takes them: each
##              names tokens (paint(accent)), not values, so the same styles go with any tokens.
##   variants   how it differs in a context, as a compact window: layers of colors and styles over the rest, each
##              platform applying them in their order where the context holds, as CSS media queries do.
## It follows the system's light or dark mode live:
##
##   themes()                       # the platform's own look, and nothing to switch to
##   themes(mono)                   # the platform's own, or mono, which the app can switch to at runtime
##   themes(mono, default = brand)  # brand, or mono
##
## Theme(), named unstyled, sets nothing: text, colors and fonts are the platform's own (theme_standard has a
## theme with a font and colors for light and dark on every platform). A theme of your own sets only what it
## changes:
##   const mono = Theme(name: "mono", tokens: Tokens(design: some(monospaced)))
##   const brand = Theme(name: "brand", tokens: Tokens(light: Palette(accent: "#1a7f37"), dark: Palette(accent: "#3fb950")))
## and one with no dark mode gives the same palette for both. One theme made from another changes only what differs,
## keeping its styles and variants: standard.with("mono", design = monospaced).
##
## Which theme is in use is the app's state: the platform shows the one it names.
##
## Every theme is compiled in, so switching costs no loading. On the web the tokens are CSS variables: light and
## dark switch through prefers-color-scheme and themes through a theme-name class, with no re-render. In
## SwiftUI colors resolve per light or dark mode as they draw, and switching theme rebuilds the root once.
import std/[options, sequtils]
import modifiers/[font, font_design, foreground_style, padding]
export options

type
  Palette* = object
    ## Colors as hex, #rrggbb, by role; "" leaves a role the platform's own color.
    primary*: string
    secondary*: string
    accent*: string
    surface*: string
    separator*: string
    secondarySurface*: string
    selection*: string
    bar*: string
    raised*: string
  TypeToken* = object
    ## How a text style looks; anything left out is the platform's default for the style.
    face* = ""      ## a font family, or "" for the system font
    size* = 0       ## in points (px on the web), or 0 for the style's size
    weight* = 0     ## 100 to 900, or 0 for the style's weight
  State* = enum
    ## What a part of a view is doing, which its style may follow.
    normal, selected, hovered, pressed, disabled,
    scrolled  ## a bar's, with its page or list scrolled under it
  Curve* = enum
    ## How a part's animation moves through its time.
    ease, linear, easeIn, easeOut, easeInOut
  Paint* = object
    ## A color: one of the theme's roles, so it follows the palette and light and dark mode, or a #rrggbb.
    role*: Option[ColorRole]
    hex*: string
    opacity*: Option[float]  ## 0 to 1; opaque by default
  Style* = object
    ## How a part of a view looks on a platform that draws its views itself (the web; a GUI or a terminal of our
    ## own), each property left out the platform's own. One that draws natively (SwiftUI) has its own look, and
    ## takes none of it. A platform draws what it can: a terminal, say, its colors and padding, in cells. Lengths
    ## are in points (px on the web).
    background*: Option[Paint]
    foreground*: Option[Paint]   ## its text
    border*: Option[Paint]
    borderWidth*: Option[float]  ## 1 by default
    borders*: set[Edges]         ## the edges with the border: top, bottom, leading, trailing; none for all
    radius*: Option[float]       ## of its corners
    padding*: Option[tuple[top, leading, bottom, trailing: float]]
    width*: Option[float]        ## at least
    height*: Option[float]       ## at least
    size*: Option[float]         ## its text's
    weight*: Option[int]         ## its text's, 100 to 900
    uppercase*: Option[bool]     ## its text in capitals
    blur*: Option[float]         ## what's behind it blurred by that many points, as a material is
    duration*: Option[float]     ## how long its animations take, in seconds; none without, the platform's own on a
                                 ## native one
    curve*: Option[Curve]        ## how they move
  PartStyle* = object
    ## A style for a part of a view, by its name, in a state. Each platform that draws its views names the parts
    ## it draws them with, in its docs:
    ##   sidebar                a split view's sidebar column    sidebar.title   its title, where it shows one (a
    ##   sidebar.row            a row of it, a link: normal,                     phone's)
    ##                          selected (the page shown's)      list.group      a group of rows, as a card: its
    ##                                                                           background and corners
    ##   sidebar.row.accessory  a row's chevron, at its end      list.separator  the line between rows: its
    ##   section.header         a section's header                               background, height and inset
    ##   toolbar                a toolbar's bar                                  (padding's leading)
    ##   toolbar.title          its title; a toolbar, and a phone's list's bar, scrolled too: with its page or
    ##                          list scrolled under it
    ##   split_view             how its sidebar collapses and, compact, how its page slides over its list: their
    ##                          duration and curve
    part*: string
    state*: State
    style*: Style
  Tokens* = object
    ## A theme's values, each left out the platform's own.
    light*: Palette                           ## colors in light mode
    dark*: Palette                            ## colors in dark mode
    design*: Option[FontDesign]               ## the font design for everything, or none for the platform's
    typography*: seq[(TextStyle, TypeToken)]  ## text styles that differ from the platform's
  Context* = enum
    ## Where a variant of a theme applies.
    compact  ## a compact window (SwiftUI's compact size class: a phone's, a narrow one)
  Variant* = object
    ## How a theme differs in a context: its colors that differ, each left "" the rest's, and styles that replace
    ## the rest's, part by part and state by state, each property one leaves out the platform's own.
    context*: Context
    light*: Palette
    dark*: Palette
    styles*: seq[PartStyle]
  Theme* = object
    name* = "unstyled"       ## for switching to it: letters, digits, - and _
    tokens*: Tokens          ## its values
    styles*: seq[PartStyle]  ## how its parts look where a platform draws them itself
    variants*: seq[Variant]  ## how it differs in contexts, applied in order
  Themes* = object
    ## The themes an app is built with: the default, and others it can switch to by name.
    default*: Theme
    options*: seq[Theme]

proc themes*(options: varargs[Theme], default = Theme()): Themes =
  ## default, the platform's own look unless it is given, until the app switches to one of the options by name.
  ## All of them are compiled in.
  Themes(default: default, options: @options)

proc all*(themes: Themes): seq[Theme] = @[themes.default] & themes.options

proc with*(theme: Theme, name: string, design: FontDesign): Theme =
  ## The theme under another name in another font design, its colors, styles and variants the same.
  result = theme
  result.name = name
  result.tokens.design = some(design)

proc with*(theme: Theme, name: string, tokens: Tokens): Theme =
  ## The theme under another name with other tokens, its styles and variants the same.
  result = theme
  result.name = name
  result.tokens = tokens

proc variant*(theme: Theme, context: Context): Variant =
  ## How the theme differs in the context: its variant for it, or one that changes nothing.
  result = Variant(context: context)
  for v in theme.variants:
    if v.context == context: return v

proc variantStyles*(theme: Theme): seq[PartStyle] =
  ## The styles of all its variants.
  for v in theme.variants: result.add v.styles

proc palettes*(theme: Theme): seq[Palette] =
  ## Every palette it has: its light and dark ones, then each variant's.
  result = @[theme.tokens.light, theme.tokens.dark]
  for v in theme.variants: result.add [v.light, v.dark]

proc adapts*(theme: Theme): bool = theme.tokens.light != theme.tokens.dark
  ## Whether it changes with light and dark mode.

proc colored*(theme: Theme): bool =
  ## Whether it sets any color.
  theme.palettes.anyIt(it != Palette())

proc followsSystem*(theme: Theme): bool = theme.adapts or theme.tokens.light.surface == ""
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
  if theme.tokens.light.surface == "": return false
  let c = rgb(theme.tokens.light.surface)
  (c shr 16 and 255) * 299 + (c shr 8 and 255) * 587 + (c and 255) * 114 < 128_000

proc colorOf*(p: Palette, role: ColorRole): string =
  case role
  of primary: p.primary
  of secondary: p.secondary
  of accent: p.accent
  of surface: p.surface
  of separator: p.separator
  of secondarySurface: p.secondarySurface
  of selection: p.selection
  of bar: p.bar
  of raised: p.raised

proc check*(themes: Themes) =
  ## Raises ValueError for a theme name that isn't letters, digits, - and _, a repeated name, or a bad color.
  var names: seq[string]
  for t in all(themes):
    if t.name == "" or t.name in names: raise newException(ValueError, "theme names are distinct and not empty: " & t.name)
    for c in t.name:
      if c notin {'a'..'z', 'A'..'Z', '0'..'9', '-', '_'}: raise newException(ValueError, "a theme name is letters, digits, - and _: " & t.name)
    names.add t.name
    for p in t.palettes:
      for role in ColorRole:
        if p.colorOf(role) != "": discard rgb(p.colorOf(role))
    for s in t.styles & t.variantStyles:
      for paint in [s.style.background, s.style.foreground, s.style.border]:
        if paint.isSome and paint.get.role.isNone: discard rgb(paint.get.hex)

proc paint*(role: ColorRole): Paint = Paint(role: some(role))
  ## The theme's color for the role.
proc paint*(role: ColorRole, opacity: float): Paint = Paint(role: some(role), opacity: some(opacity))
  ## The theme's color for the role, see-through: 0.5 is half.
proc paint*(hex: string): Paint = Paint(hex: hex)
  ## A #rrggbb color.

proc insets*(vertical, horizontal: float): tuple[top, leading, bottom, trailing: float] =
  (vertical, horizontal, vertical, horizontal)

proc style*(part: string, style: Style, state = normal): PartStyle = PartStyle(part: part, state: state, style: style)
  ## The part's style in the state: style("sidebar.row", Style(radius: some(6.0)), selected).

proc styleOf*(theme: Theme, part: string, state: State): Option[Style] =
  ## The theme's style for the part in the state, if it has one.
  for s in theme.styles:
    if s.part == part and s.state == state: return some(s.style)

proc colorIn*(theme: Theme, context: Context, role: ColorRole, dark: bool): string =
  ## The theme's color for the role in the context: its variant's, or the rest's.
  let v = theme.variant(context)
  let c = (if dark: v.dark else: v.light).colorOf(role)
  if c != "": c else: (if dark: theme.tokens.dark else: theme.tokens.light).colorOf(role)

proc typeToken*(theme: Theme, style: TextStyle): TypeToken =
  for (s, t) in theme.tokens.typography:
    if s == style: return t
