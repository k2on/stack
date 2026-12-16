## Renders views as SwiftUI source: components become model structs and views (swiftui), and views drawn as they
## come are NodeView (nodes); the app around them is the router's (router_platform_apple). Each primitive and modifier is a
## file in ui_platform_apple/primitives or ui_platform_apple/modifiers, named as in ui, with its SwiftUI and the
## Swift it needs beside it (font.swift). A modifier with no SwiftUI of its own is SwiftUI's of the same name.
import std/[sequtils, strutils]
import ui
import ui_platform_apple/[swift, themes, core, nodes]
export swift, themes, core, nodes

importFolder("ui_platform_apple/primitives")
importFolder("ui_platform_apple/modifiers")

proc sameName(props: Props): string = ""
  ## For a modifier with no SwiftUI of its own: SwiftUI's of the same name (see swiftModifier).

let rules*: seq[SwiftRule] = eachFile("ui_platform_apple/primitives", (kind, SwiftView(file.swift)))
  ## How ui's primitives are drawn.
let modifiers*: seq[SwiftModifier] = eachFile("ui_platform_apple/modifiers",
  (kind, SwiftModifierCall(when compiles(file.swift): file.swift else: sameName)))
  ## How ui's modifiers apply. Fonts and colors come from the theme (see `swiftTheme`).

const support* = (eachFile("ui_platform_apple/primitives", sibling(".swift")) &
                  eachFile("ui_platform_apple/modifiers", sibling(".swift"))).filterIt(it != "").join("\n")
  ## Swift that ui's primitives and modifiers use; the themes' Swift comes with `swiftTheme`.

proc swiftFor(rules: openArray[SwiftRule], view: string, props: Props, children: seq[string]): string =
  let kids = children.mapIt(it.indent(4)).join("\n")
  for r in rules:
    if r.kind == view: return r.swift(props, kids)
  raise newException(ValueError, "no Swift for " & view)

proc swiftModifier(mods: openArray[SwiftModifier], name: string, props: Props): string =
  for m in mods:
    if m.name == name:
      let code = m.swift(props)
      return if code != "": code else: "." & name & "(" & props.mapIt(it[1]).join(", ") & ")"
  raise newException(ValueError, "no Swift for the modifier " & name)

proc primitiveSwift*(kind: string, props: Props, children: string): string =
  ## A primitive's SwiftUI, for a platform drawing its own primitives with ui's (router's link is a button).
  swiftFor(rules, kind, props, @[children])

proc modifierSwift*(name: string, props: Props): string =
  ## A modifier's SwiftUI call, as for primitiveSwift.
  swiftModifier(modifiers, name, props)

# ---- components ----
# A component's Shape becomes model structs, read from the core's view model in data's binary format, and a SwiftUI
# view that shows them. The shell gets the whole screen's model in one call (see core), however deeply components
# nest, as each model holds its children's.

proc reads(f: ModelField): string =
  ## The Swift that reads the field from a Reader, r.
  case f.kind
  of fkText: "r.string()"
  of fkInt: "r.int()"
  of fkBool: "r.bool()"
  of fkList: "r.list { " & f.model & "(&$0) }"
  of fkModel: f.model & "(&r)"

proc swiftType(f: ModelField): string =
  case f.kind
  of fkText: "String"
  of fkInt: "Int"
  of fkBool: "Bool"
  of fkList: "[" & f.model & "]"
  of fkModel: f.model

type Swift = object
  rules: seq[SwiftRule]
  mods: seq[SwiftModifier]

proc swiftBody(sw: Swift, nodes: seq[ShapeNode], model: string, depth: int): string

proc swiftProps(props: seq[ShapeProp], model: string): Props =
  props.mapIt((it.name, if it.field != "": model & "." & it.field
                        elif it.typ == "int": it.literal
                        elif it.typ == "string": swiftString(it.literal)
                        else: "." & it.literal))

proc withModifiers(sw: Swift, code: string, n: ShapeNode, model: string): string =
  result = code
  for m in n.modifiers: result.add "\n    " & swiftModifier(sw.mods, m.name, swiftProps(m.props, model))

proc swiftBody(sw: Swift, n: ShapeNode, model: string, depth: int): string =
  case n.kind
  of skView:
    result = swiftFor(sw.rules, n.view, swiftProps(n.props, model),
                      n.children.mapIt(swiftBody(sw, it, model, depth + 1)))
    result = withModifiers(sw, result, n, model)
  of skIf:
    var s = "if " & model & "." & n.cond & " {\n" & swiftBody(sw, n.then, model, depth)
    if n.otherwise.len > 0: s.add "\n} else {\n" & swiftBody(sw, n.otherwise, model, depth)
    result = s & "\n}"
  of skFor:
    let item = "item" & $depth
    result = "ForEach(Array(" & model & "." & n.list & ".enumerated()), id: \\.offset) { _, " & item & " in\n" &
      swiftBody(sw, n.body, item, depth + 1) & "\n}"
  of skChild:
    result = withModifiers(sw, n.component[0].toUpperAscii & n.component[1 .. ^1] & "View(model: " & model & "." &
                           n.slot & ")", n, model)

proc swiftBody(sw: Swift, nodes: seq[ShapeNode], model: string, depth: int): string =
  nodes.mapIt(swiftBody(sw, it, model, depth).indent(4)).join("\n")

proc swiftView*(shape: Shape, rules: openArray[SwiftRule] = rules, mods: openArray[SwiftModifier] = modifiers): string =
  ## The component's SwiftUI view, which shows its model.
  let sw = Swift(rules: @rules, mods: @mods)
  let view = shape.name[0].toUpperAscii & shape.name[1 .. ^1] & "View"
  let body = swiftBody(sw, shape.body, "model", 1)
  # a view whose parts send the core messages (a picker's core.selection) has the core
  let core = if "core." in body: "    @Environment(Core.self) private var core\n" else: ""
  "struct " & view & ": View {\n    let model: " & shape.models[0].name & "\n" & core & "\n" &
    "    var body: some View {\n" & body.indent(8) & "\n    }\n}\n"

proc swiftui*(shape: Shape, rules: openArray[SwiftRule] = rules, mods: openArray[SwiftModifier] = modifiers): string =
  ## The component's model structs, read from the core's view model, and its view.
  for m in shape.models:
    result.add "struct " & m.name & " {\n"
    for f in m.fields: result.add "    let " & f.name & ": " & swiftType(f) & "\n"
    result.add "\n    init(_ r: inout Reader) {\n"
    for f in m.fields: result.add "        " & f.name & " = " & reads(f) & "\n"
    result.add "    }\n}\n\n"
  result.add swiftView(shape, rules, mods)
