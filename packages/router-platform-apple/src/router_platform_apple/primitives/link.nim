## link(to, child): a NavigationLink whose value is the path.
import ui_platform_apple

proc swift*(props: Props, children: string): string =
  "NavigationLink(value: " & props.prop("to") & ") {\n" & children & "\n}"
