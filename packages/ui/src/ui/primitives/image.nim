## A picture from a URL, at its own size, like SwiftUI's AsyncImage. `label` says what it shows, for those who can't
## see it: a screen reader reads it, and a browser shows it if the picture doesn't load.
import ../view

primitive image(source: string, label: string)

runnableExamples:
  import ui
  let view = image("https://upload.wikimedia.org/wikipedia/commons/thumb/4/47/PNG_transparency_demonstration_1.png/250px-PNG_transparency_demonstration_1.png",
                   "Five dice, red, green, yellow, blue and white")
