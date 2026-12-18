## splitView(sidebar, detail): SwiftUI's NavigationSplitView, its columns shown those the data says (Core.columns,
## in split_view.swift), so its sidebar button sets them, and on a phone, where it shows one, that one
## (Core.compactColumn), so its back button sets it. Its page is in a ScrollView, as a native app's is, so it
## scrolls where it's taller than its column.
import std/strutils
import ui_platform_apple

proc swift*(props: Props, children: seq[string]): string =
  "NavigationSplitView(columnVisibility: core.columns, preferredCompactColumn: core.compactColumn) {\n" & children[0].indent(4) & "\n} detail: {\n    ScrollView {\n" & children[1].indent(8) & "\n    }\n}"
