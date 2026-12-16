## sidebar(rows...): a List in the sidebar style, its selection the path shown (Core.route, in sidebar.swift).
import std/[sequtils, strutils]
import ui_platform_apple

proc swift*(props: Props, children: seq[string]): string =
  "List(selection: core.route) {\n" & children.mapIt(it.indent(4)).join("\n") & "\n}\n.listStyle(.sidebar)"
