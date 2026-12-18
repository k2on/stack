## image(source, label): an AsyncImage of the source (see image.swift: a relative one is the app's site's, as a
## page's is), at its own size or smaller to fit its room, as many pixels to a point as its name says (name@2x.png), nothing in its place until
## it loads, with the label as what VoiceOver reads. With dark, that source when the color scheme is dark
## (ColorSchemed, in image.swift).
import std/strutils
import ../swift

proc swift*(props: Props, children: string): string =
  ## With contentMode fill, the image resizable and scaled to fill, in a frame as large as there's room for, at
  ## its alignment, clipped to it.
  let source = props.prop("source")
  let fill = props.prop("contentMode", "") == ".fill"
  let shown = if fill: "image.resizable().scaledToFill()"
              else: "ViewThatFits {\n            image\n            image.resizable().scaledToFit()\n        }"
  "ColorSchemed(source: " & source & ", dark: " & props.prop("dark", "\"\"") & ") { source in\n" &
    "    AsyncImage(url: ImageSource.url(source), scale: ImageSource.scale(source)) { phase in\n" &
    "        if let image = phase.image {\n            " & shown.replace("\n", "\n    ") &
    "\n        } else if phase.error == nil {\n            ImageLoading()\n        }\n    }\n}\n" &
    (if fill: ".frame(maxWidth: .infinity, maxHeight: .infinity, alignment: " & props.prop("alignment", ".center") &
              ")\n.clipped()\n" else: "") &
    ".accessibilityLabel(" & props.prop("label") & ")"

const swiftEnum* = (name: "ContentMode", swift: "ContentMode", renamed: newSeq[(string, string)]())
