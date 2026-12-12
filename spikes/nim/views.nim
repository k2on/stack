## A view DSL: `view name: body`. The macro turns body into a proc that renders
## HTML at runtime, and writes name.swift (SwiftUI) at compile time.
## Forms: vstack: / hstack: blocks, `text expr`, and `for i in 0 ..< count:`.
## Expressions: literals, variables and calls to query procs.
## The Swift file goes to the folder given by -d:swiftDir (default: the current one).
import std/[macros, strutils]

const swiftDir {.strdefine.} = "."

proc escapeHtml*(s: string): string =
  for c in s:
    case c
    of '&': result.add "&amp;"
    of '<': result.add "&lt;"
    of '>': result.add "&gt;"
    else: result.add c

proc htmlOf(n: NimNode): NimNode =
  ## Statements that append this node's HTML to `result`.
  case n.kind
  of nnkStmtList:
    result = newStmtList()
    for child in n: result.add htmlOf(child)
  of nnkCommand, nnkCall:
    case n[0].strVal
    of "text":
      let value = n[1]
      result = quote do: result.add "<span>" & escapeHtml(`value`) & "</span>"
    of "vstack", "hstack":
      let open = "<div style=\"display:flex;flex-direction:" & (if n[0].strVal == "vstack": "column" else: "row") & "\">"
      let body = htmlOf(n[1])
      result = quote do:
        result.add `open`
        `body`
        result.add "</div>"
    else: error("views can't contain " & n.repr, n)
  of nnkForStmt:
    result = nnkForStmt.newTree(n[0], n[1], htmlOf(n[2]))
  else: error("views can't contain " & n.repr, n)

proc swiftExpr(e: NimNode): string =
  case e.kind
  of nnkStrLit: "\"" & e.strVal & "\""
  of nnkIntLit: $e.intVal
  of nnkIdent, nnkSym: e.strVal
  of nnkCall:
    var args: seq[string]
    for a in e[1 .. ^1]: args.add swiftExpr(a)
    "app." & e[0].strVal & "(" & args.join(", ") & ")"
  else: error("views can't contain " & e.repr, e)

proc swiftOf(n: NimNode, depth: int): string =
  let pad = repeat("    ", depth)
  proc children(body: NimNode): string =
    for child in body: result.add swiftOf(child, depth + 1)
  case n.kind
  of nnkCommand, nnkCall:
    case n[0].strVal
    of "text": pad & "Text(" & swiftExpr(n[1]) & ")\n"
    of "vstack": pad & "VStack {\n" & children(n[1]) & pad & "}\n"
    of "hstack": pad & "HStack {\n" & children(n[1]) & pad & "}\n"
    else: error("views can't contain " & n.repr, n)
  of nnkForStmt:
    # for i in 0 ..< count
    let range = n[1]
    pad & "ForEach(" & swiftExpr(range[1]) & "..<" & swiftExpr(range[2]) & ", id: \\.self) { " &
      n[0].strVal & " in\n" & children(n[2]) & pad & "}\n"
  else: error("views can't contain " & n.repr, n)

macro view*(name: untyped, body: untyped): untyped =
  let typ = capitalizeAscii(name.strVal) & "View"
  writeFile(swiftDir & "/" & name.strVal & ".swift",
    "// Generated from the `" & name.strVal & "` view.\nimport SwiftUI\n\nstruct " & typ & ": View {\n" &
    "    let app: App\n    var body: some View {\n" & swiftOf(body[0], 2) & "    }\n}\n")
  let html = htmlOf(body)
  result = quote do:
    proc `name`(): string = `html`
