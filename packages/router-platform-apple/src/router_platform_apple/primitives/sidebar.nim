## sidebar(rows...): a List in the sidebar style, its selection the path shown (Core.route, in sidebar.swift). A
## link in it is the row SwiftUI's sidebars have, a NavigationLink to its path with the link's label, not the
## link's button: the list selects it on a click, a tap or the arrow keys, which shows its page, and highlights it,
## its label in the row's color. On macOS the list draws no background of its own, so the sidebar is the split
## view's glass to the top: the list's background stops under the title bar, a band of the glass above it behind the
## traffic lights on macOS 26.
import std/[sequtils, strutils]
import ui_platform_apple

proc rows(code: string): string =
  ## Each link's view, LinkView(model: m) { label }, as a row: NavigationLink(value: m.toValue) { label }, its
  ## frame under its path, where a screenshot's pointer can go (see ui_platform_apple's Screenshots).
  const link = "LinkView(model: "
  var i = 0
  while true:
    let at = code.find(link, i)
    if at < 0: break
    let model = at + link.len
    var close = model  # the ) that closes LinkView(, past any in the model, LinkModel(to: "/")
    var parens = 1
    var quoted = false
    while close < code.len:
      if code[close] == '"' and code[close - 1] != '\\': quoted = not quoted
      elif not quoted and code[close] == '(': inc parens
      elif not quoted and code[close] == ')':
        dec parens
        if parens == 0: break
      inc close
    let value = code[model ..< close] & ".toValue"
    # the label's block: from its { to the } that closes it
    let open = code.find('{', close)
    var depth = 0
    var j = open
    while j < code.len:
      if code[j] == '{': inc depth
      elif code[j] == '}':
        dec depth
        if depth == 0: break
      inc j
    result.add code[i ..< at] & "NavigationLink(value: " & value & ")" & code[close + 1 .. j] &
      "\n.framed(\"tag:\" + " & value & ")"
    i = j + 1
  result.add code[i .. ^1]

proc swift*(props: Props, children: seq[string]): string =
  "List(selection: core.route) {\n" & children.mapIt(rows(it).indent(4)).join("\n") & "\n}\n.listStyle(.sidebar)\n#if os(macOS)\n.scrollContentBackground(.hidden)\n#endif"
