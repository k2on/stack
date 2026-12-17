## section(header, content): a Section with the header as its title.
import ../swift

proc swift*(props: Props, children: string): string =
  "Section(" & props.prop("header") & ") {\n" & children & "\n}"
