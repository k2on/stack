## .toolbar(items...): SwiftUI's own, each item a ToolbarItem.
import std/[sequtils, strutils]
import ../swift

proc swift*(props: Props, children: seq[string]): string =
  ".toolbar {\n" & children.mapIt("ToolbarItem {\n" & it.indent(4) & "\n}").join("\n").indent(4) & "\n}"
