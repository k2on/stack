## Renders views as SwiftUI source: components become model structs and views (swiftui); the app around them is
## the router's (router_platform_apple). Each primitive and modifier is a
## file in ui_platform_apple/primitives or ui_platform_apple/modifiers, named as in ui, with its SwiftUI and the
## Swift it needs beside it (font.swift). A modifier with no SwiftUI of its own is SwiftUI's of the same name.
import std/[sequtils, strutils]
import ui
import ui_platform_apple/[swift, themes, core]
export swift, themes, core

importFolder("ui_platform_apple/primitives")
importFolder("ui_platform_apple/modifiers")

proc sameName(props: Props): string = ""
  ## For a modifier with no SwiftUI of its own: SwiftUI's of the same name (see swiftModifier).

let rules*: seq[SwiftRule] = eachFile("ui_platform_apple/primitives", (kind, swiftView(file.swift)))
  ## How ui's primitives are drawn.
let modifiers*: seq[SwiftModifier] = eachFile("ui_platform_apple/modifiers",
  (kind, swiftModifierCall(when compiles(file.swift): file.swift else: sameName)))
  ## How ui's modifiers apply. Fonts and colors come from the theme (see `swiftTheme`).

let swiftEnums*: seq[SwiftEnum] = (eachFile("ui_platform_apple/primitives",
    when compiles(file.swiftEnum): @[file.swiftEnum] else: newSeq[SwiftEnum]()) &
  eachFile("ui_platform_apple/modifiers",
    when compiles(file.swiftEnum): @[file.swiftEnum] else: newSeq[SwiftEnum]())).concat
  ## The SwiftUI type of each of ui's prop enums.

let enumValues = propEnums()

const support* = (eachFile("ui_platform_apple/primitives", sibling(".swift")) &
                  eachFile("ui_platform_apple/modifiers", sibling(".swift"))).filterIt(it != "").join("\n")
  ## Swift that ui's primitives and modifiers use; the themes' Swift comes with `swiftTheme`.

proc swiftFor(rules: openArray[SwiftRule], view: string, props: Props, children: seq[string]): string =
  for r in rules:
    if r.kind == view: return r.swift(props, children)
  raise newException(ValueError, "no Swift for " & view)

proc swiftModifier(mods: openArray[SwiftModifier], name: string, props: Props, children: seq[string] = @[]): string =
  for m in mods:
    if m.name == name:
      let code = m.swift(props, children)
      return if code == nothing: "" elif code != "": code else: "." & name & "(" & props.mapIt(it[1]).join(", ") & ")"
  raise newException(ValueError, "no Swift for the modifier " & name)

# ---- components ----
# A component's Shape becomes model structs, read from the core's view model in data's binary format, and a SwiftUI
# view that shows them. The shell gets the whole screen's model in one call (see core), however deeply components
# nest, as each model holds its children's.

proc swiftEnum(name: string): SwiftEnum =
  for e in swiftEnums:
    if e.name == name: return e
  raise newException(ValueError, "no SwiftUI type for " & name & ", so it can't come from the model")

proc swiftCase(e: SwiftEnum, value: string): string =
  ## A value of the enum in Swift: .leading.
  for (nim, swift) in e.renamed:
    if nim == value: return "." & swift
  "." & value

proc literalCase(typ, value: string): string =
  ## A prop enum's value given in the view: its Swift type's case, or .value for an enum only ever given
  ## (buttonStyle's).
  for e in swiftEnums:
    if e.name == typ: return swiftCase(e, value)
  "." & value

proc isEnum(f: ModelField): bool = f.kind == fkText and f.model notin ["", "string"]

proc reads(f: ModelField): string =
  ## The Swift that reads the field from a Reader, r: a prop enum's value as its SwiftUI type, a length as a
  ## CGFloat, so views use them as they are.
  case f.kind
  of fkText:
    if not f.isEnum: return "r.string()"
    let e = swiftEnum(f.model)
    var values: seq[string]
    for (name, vs) in enumValues:
      if name == f.model: values = vs
    result = "switch r.string() {\n"
    for v in values: result.add "        case " & swiftString(v) & ": " & swiftCase(e, v) & "\n"
    result.add "        default: " & swiftCase(e, values[0]) & "\n        }"
  of fkInt: result = "r.length()"
  of fkBool: result = "r.bool()"
  of fkList: result = "r.list { " & f.model & "(&$0) }"
  of fkModel: result = f.model & "(&r)"

proc swiftType(f: ModelField): string =
  case f.kind
  of fkText: (if f.isEnum: swiftEnum(f.model).swift else: "String")
  of fkInt: "CGFloat"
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
                        else: literalCase(it.typ, it.literal)))

proc swiftBody(sw: Swift, n: ShapeNode, model: string, depth: int): string

proc withModifiers(sw: Swift, code: string, n: ShapeNode, model: string): string =
  result = code
  for m in n.modifiers:
    result.add "\n    " & swiftModifier(sw.mods, m.name, swiftProps(m.props, model),
                                       m.children.mapIt(swiftBody(sw, it, model, 1))).replace("\n", "\n    ")

proc swiftBody(sw: Swift, n: ShapeNode, model: string, depth: int): string =
  case n.kind
  of skView:
    # a view sees its own modifiers' props too, as <modifier>.<prop> (a picker its .pickerStyle), as the web's do
    var props = swiftProps(n.props, model)
    for m in n.modifiers:
      for (k, v) in swiftProps(m.props, model): props.add (m.name & "." & k, v)
    result = swiftFor(sw.rules, n.view, props, n.children.mapIt(swiftBody(sw, it, model, depth + 1)))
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
    # a child's slots are trailing closures: Child(model: m.child) { slot } or, with several, labelled ones
    let typeName = n.component[0].toUpperAscii & n.component[1 .. ^1]
    let childModel = if n.slot == ".": model
                     elif n.slot != "": model & "." & n.slot
                     else: typeName & "Model(" & swiftProps(n.args, model).mapIt(it[0] & ": " & it[1]).join(", ") & ")"
    var call = typeName & "View(model: " & childModel & ")"
    for i, v in n.slotViews:
      let label = if i == 0: " " else: " " & n.slotNames[i] & ": "
      call.add label & "{\n" & swiftBody(sw, v, model, depth + 1).indent(4) & "\n}"
    result = withModifiers(sw, call, n, model)
  of skSlot:
    result = withModifiers(sw, n.slotName, n, model)

proc swiftBody(sw: Swift, nodes: seq[ShapeNode], model: string, depth: int): string =
  nodes.mapIt(swiftBody(sw, it, model, depth).indent(4)).join("\n")

proc swiftView*(shape: Shape, rules: openArray[SwiftRule] = rules, mods: openArray[SwiftModifier] = modifiers): string =
  ## The component's SwiftUI view, which shows its model.
  let sw = Swift(rules: @rules, mods: @mods)
  let typeName = if shape.typeName != "": shape.typeName else: shape.name[0].toUpperAscii & shape.name[1 .. ^1]
  let body = swiftBody(sw, shape.body, "model", 1)
  # a view whose parts send the core messages (a picker's core.selection) has the core
  let core = if "core." in body: "    @Environment(Core.self) private var core\n" else: ""
  # each slot is a generic view, given as a trailing closure: LayoutView(model: m) { page }
  let generics = shape.slots.mapIt(it[0].toUpperAscii & it[1 .. ^1])
  var slots, inits = ""
  for i, s in shape.slots:
    slots.add "    let " & s & ": " & generics[i] & "\n"
  if shape.slots.len > 0:
    inits = "\n    init(model: " & shape.models[0].name &
      toSeq(0 ..< shape.slots.len).mapIt(", @ViewBuilder " & shape.slots[it] & ": () -> " & generics[it]).join &
      ") {\n        self.model = model\n" &
      shape.slots.mapIt("        self." & it & " = " & it & "()\n").join & "    }\n"
  let generic = if generics.len > 0: "<" & generics.mapIt(it & ": View").join(", ") & ">" else: ""
  "struct " & typeName & "View" & generic & ": View {\n    let model: " & shape.models[0].name & "\n" & slots & core &
    inits & "\n    var body: some View {\n" & body.indent(8) & "\n    }\n}\n"

proc swiftModel*(m: ModelType): string =
  ## A model struct, read from the core's view model, or made of its fields by a parent (link(r.path, ...)).
  result = "struct " & m.name & " {\n"
  for f in m.fields: result.add "    let " & f.name & ": " & swiftType(f) & "\n"
  result.add "\n    init(" & m.fields.mapIt(it.name & ": " & swiftType(it)).join(", ") & ") {\n"
  for f in m.fields: result.add "        self." & f.name & " = " & f.name & "\n"
  result.add "    }\n"
  result.add "\n    init(_ r: inout Reader) {\n"
  for f in m.fields: result.add "        " & f.name & " = " & reads(f) & "\n"
  result.add "    }\n}\n\n"

proc swiftui*(shape: Shape, rules: openArray[SwiftRule] = rules, mods: openArray[SwiftModifier] = modifiers,
              emitted: var seq[string]): string =
  ## The component's model structs not emitted already (a child's model is in its parent's too), and its view.
  for m in shape.models:
    if m.name notin emitted:
      emitted.add m.name
      result.add swiftModel(m)
  result.add swiftView(shape, rules, mods)

proc swiftui*(shape: Shape, rules: openArray[SwiftRule] = rules, mods: openArray[SwiftModifier] = modifiers): string =
  ## The component's model structs and its view.
  var emitted: seq[string]
  swiftui(shape, rules, mods, emitted)
