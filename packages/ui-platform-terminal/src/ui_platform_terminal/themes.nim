## The colors of ui's roles in a terminal. Unstyled for now: the terminal's own colors, so an app follows the
## reader's color scheme, light or dark: text in its foreground on its background, secondary text dim, the accent
## its blue, lines its grey, a selection in reverse video, a faint tint a step of the 256 colors' grey ramp. A
## theme's palette (theme_standard's), as 24-bit color mapped to what the terminal has, is to come: it goes here,
## as a Theme beside dark.
import ui
import cells

type Appearance* = object
  ## What the colors depend on: whether the terminal is dark (its background, or the browser's color scheme).
  dark*: bool

proc foreground*(a: Appearance, role: ColorRole): Look =
  ## How text in the role's color is drawn.
  case role
  of secondary: Look(attrs: {dim})
  of accent: Look(fg: ansiColor(if a.dark: 12 else: 4))
  of separator: Look(fg: ansiColor(8))
  of selection: Look(attrs: {reverse})
  else: Look()

proc background*(a: Appearance, role: ColorRole, opacity = 100): Look =
  ## How a background in the role's color is drawn: the terminal's own for most, reverse video for a selection,
  ## and with an opacity under 100, a tint of the text's color over the background, a step or a few of the grey
  ## ramp from the terminal's black or white.
  if role == selection: return Look(attrs: {reverse})
  if opacity < 100 and role in {primary, secondary, separator}:
    let steps = max(1, min(8, (opacity + 1) div 2))
    return Look(bg: indexedColor(if a.dark: 233 + steps else: 256 - steps))
  Look()

proc over*(inner, outer: Look): Look =
  ## inner's colors where it sets them, else outer's, and both's attributes.
  result = outer
  if inner.fg.kind != terminal: result.fg = inner.fg
  if inner.bg.kind != terminal: result.bg = inner.bg
  result.attrs = outer.attrs + inner.attrs
