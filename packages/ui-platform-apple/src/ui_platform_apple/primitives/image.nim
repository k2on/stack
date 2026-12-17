## image(source, label): an AsyncImage of the source's URL, at its own size, nothing in its place until it loads,
## with the label as what VoiceOver reads.
import ../swift

proc swift*(props: Props, children: string): string =
  "AsyncImage(url: URL(string: " & props.prop("source") & ")) { image in\n    image\n} placeholder: {\n    EmptyView()\n}\n" &
    ".accessibilityLabel(" & props.prop("label") & ")"
