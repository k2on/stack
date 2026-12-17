## image(source, label): an AsyncImage of the source (see image.swift: a relative one is the app's site's, as a
## page's is), at its own size or smaller to fit its room, as many pixels to a point as its name says (name@2x.png), nothing in its place until
## it loads, with the label as what VoiceOver reads.
import ../swift

proc swift*(props: Props, children: string): string =
  let source = props.prop("source")
  "AsyncImage(url: ImageSource.url(" & source & "), scale: ImageSource.scale(" & source & ")) { phase in\n" &
    "    if let image = phase.image {\n        ViewThatFits {\n            image\n            image.resizable().scaledToFit()\n        }\n    } else if phase.error == nil {\n        ImageLoading()\n    }\n}\n" &
    ".accessibilityLabel(" & props.prop("label") & ")"
