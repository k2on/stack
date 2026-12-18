## A picture from a URL, at its own size, like SwiftUI's AsyncImage. `label` says what it shows, for those who can't
## see it: a screen reader reads it, and a browser shows it if the picture doesn't load. At its own size, or smaller
## to fit its room (contentMode fit, the default); or, with contentMode fill, as SwiftUI's scaledToFill, filling
## its room, what doesn't fit cut off, the part kept by its alignment, centered by default. With dark, that source
## instead in dark mode.
##   image("shot.png", "The app", contentMode = fill, alignment = top, dark = "shot-dark.png")
import ../view, ../modifiers/frame
export Alignment

propEnum:
  type ContentMode* = enum fit, fill

primitive image(source: string, label: string, contentMode: Option[ContentMode], alignment: Option[Alignment],
                dark: Option[string])

runnableExamples:
  import ui
  let view = image("https://upload.wikimedia.org/wikipedia/commons/thumb/4/47/PNG_transparency_demonstration_1.png/250px-PNG_transparency_demonstration_1.png",
                   "Five dice, red, green, yellow, blue and white")
