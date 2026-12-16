## splitView(sidebar, detail): SwiftUI's NavigationSplitView.
import std/strutils
import ui_platform_apple

proc swift*(props: Props, children: seq[string]): string =
  "NavigationSplitView {\n" & children[0].indent(4) & "\n} detail: {\n" & children[1].indent(4) & "\n}"
