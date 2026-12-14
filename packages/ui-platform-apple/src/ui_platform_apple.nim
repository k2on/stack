## Renders views as SwiftUI source: components become model structs and views, and primitives and modifiers are
## one file each in ui_platform_apple/primitives and ui_platform_apple/modifiers, as in ui.
import std/[options, sequtils, strutils]
import ui
import ui_platform_apple/[swift, themes, core]
import ui_platform_apple/primitives/[text, vstack, hstack, spacer, picker]
import ui_platform_apple/modifiers/[font, font_design, color, theme_name]
export swift, themes.swiftTheme, core.coreHeader, core.exportCore

const primitiveRules = [textSwift, vstackSwift, hstackSwift, spacerSwift, pickerSwift]
const modifierRules = [fontSwift, fontDesignSwift, colorSwift, themeSwift]

proc primitives*(view: string, props: seq[(string, string)], children: string): Option[string] =
  ## ui's own primitives.
  for rule in primitiveRules:
    let code = rule(view, props, children)
    if code.isSome: return code

proc modifiers*(name: string, props: seq[(string, string)]): Option[string] =
  ## ui's own modifiers. Fonts and colors come from the theme (see `swiftTheme`).
  for rule in modifierRules:
    let code = rule(name, props)
    if code.isSome: return code

const support* = colorSupport & "\n" & fontSupport & "\n" & fontDesignSupport & "\n" & themeNameSupport
  ## Swift that ui's modifiers use; the themes' Swift comes with `swiftTheme`.

proc swiftFor(rules: openArray[SwiftRule], view: string, props: seq[(string, string)], children: seq[string]): string =
  let kids = children.mapIt(it.indent(4)).join("\n")
  for rule in rules:
    let code = rule(view, props, kids)
    if code.isSome: return code.get
  raise newException(ValueError, "no Swift for " & view)

proc swiftModifier(mods: openArray[SwiftModifier], name: string, props: seq[(string, string)]): string =
  for m in mods:
    let code = m(name, props)
    if code.isSome: return code.get
  raise newException(ValueError, "no Swift for the modifier " & name)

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

proc swiftProps(props: seq[ShapeProp], model: string): seq[(string, string)] =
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

proc uses(nodes: seq[ShapeNode], view: string): bool =
  for n in nodes:
    case n.kind
    of skView:
      if n.view == view or uses(n.children, view): return true
    of skIf:
      if uses(n.then, view) or uses(n.otherwise, view): return true
    of skFor:
      if uses(n.body, view): return true
    of skChild: discard

proc swiftui*(shape: Shape, rules: openArray[SwiftRule] = [SwiftRule(primitives)],
              mods: openArray[SwiftModifier] = [SwiftModifier(modifiers)]): string =
  ## The component's model structs and its view.
  let sw = Swift(rules: @rules, mods: @mods)
  for m in shape.models:
    result.add "struct " & m.name & " {\n"
    for f in m.fields: result.add "    let " & f.name & ": " & swiftType(f) & "\n"
    result.add "\n    init(_ r: inout Reader) {\n"
    for f in m.fields: result.add "        " & f.name & " = " & reads(f) & "\n"
    result.add "    }\n}\n\n"
  let view = shape.name[0].toUpperAscii & shape.name[1 .. ^1] & "View"
  # a view with a picker sends the core messages
  let core = if uses(@[shape.body], "picker"): "    @Environment(Core.self) private var core\n" else: ""
  result.add "struct " & view & ": View {\n    let model: " & shape.models[0].name & "\n" & core & "\n" &
    "    var body: some View {\n" & swiftBody(sw, shape.body, "model", 1).indent(8) & "\n    }\n}\n"

proc swiftApp*(root: Shape, shapes: openArray[Shape], theme: Themes = standard,
               rules: openArray[SwiftRule] = [SwiftRule(primitives)],
               mods: openArray[SwiftModifier] = [SwiftModifier(modifiers)], support: openArray[string] = [support]): string =
  ## One Swift file for a screen: every component, the themes, the core (see core), and CoreView, the app's root,
  ## which shows the core's model in the default theme until a view names another. The app's bridging header
  ## includes coreHeader, and the app exports the core (exportCore).
  let name = root.name[0].toUpperAscii & root.name[1 .. ^1] & "View"
  result = "// Generated by ui_platform_apple.\nimport Foundation\nimport Observation\nimport SwiftUI\n" &
    "#if canImport(UIKit)\nimport UIKit\n#else\nimport AppKit\n#endif\n\n" &
    "/// The view model the core gives: the root component's.\ntypealias Model = " & root.models[0].name & "\n\n" &
    "/// The app's root: the core's model, shown as it changes.\nstruct CoreView: View {\n" &
    "    @State private var core = Core()\n\n" &
    "    var body: some View {\n        ThemeRoot { " & name & "(model: core.model) }\n" &
    "            .environment(core)\n    }\n}\n"
  result.add "\n" & coreSupport
  result.add "\n" & swiftTheme(theme) & "\n" & themesSupport
  for s in support: result.add "\n" & s
  if shapes.anyIt(uses(@[it.body], "picker")): result.add "\n" & pickerSupport
  for s in shapes: result.add "\n" & swiftui(s, rules, mods)
