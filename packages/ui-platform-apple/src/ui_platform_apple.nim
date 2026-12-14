## Renders views as SwiftUI source: components become model structs and views, and primitives and modifiers are
## one file each in ui_platform_apple/primitives and ui_platform_apple/modifiers, as in ui.
import std/[json, options, sequtils, strutils]
import ui
import ui_platform_apple/[swift, themes]
import ui_platform_apple/primitives/[text, vstack, hstack, picker]
import ui_platform_apple/modifiers/[font, font_design, color, theme_name]
export swift, themes.swiftTheme, picker.exportSelect

const primitiveRules = [textSwift, vstackSwift, hstackSwift, pickerSwift]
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
# A component's Shape becomes Decodable model structs and a SwiftUI view that reads them. The app exports one C
# function, stack_model, which returns the root component's model as JSON: one call per update, however deeply
# components nest, as each model holds its children's.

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

proc swiftui*(shape: Shape, rules: openArray[SwiftRule] = [SwiftRule(primitives)],
              mods: openArray[SwiftModifier] = [SwiftModifier(modifiers)]): string =
  ## The component's model structs and its view.
  let sw = Swift(rules: @rules, mods: @mods)
  for m in shape.models:
    result.add "struct " & m.name & ": Decodable {\n"
    for f in m.fields: result.add "    let " & f.name & ": " & swiftType(f) & "\n"
    result.add "}\n\n"
  let view = shape.name[0].toUpperAscii & shape.name[1 .. ^1] & "View"
  result.add "struct " & view & ": View {\n    let model: " & shape.models[0].name & "\n\n" &
    "    var body: some View {\n" & swiftBody(sw, shape.body, "model", 1).indent(8) & "\n    }\n}\n"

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

proc swiftApp*(root: Shape, shapes: openArray[Shape], theme: Themes = standard,
               rules: openArray[SwiftRule] = [SwiftRule(primitives)],
               mods: openArray[SwiftModifier] = [SwiftModifier(modifiers)], support: openArray[string] = [support]): string =
  ## One Swift file for a screen: every component, the themes, and rootModel(), which makes the single call into
  ## the app. Wrap the root view in StackThemeRoot { ... } for the theme; a view with .theme(name) shows another.
  result = "// Generated by ui_platform_apple.\nimport Foundation\nimport SwiftUI\n#if canImport(UIKit)\nimport UIKit\n#else\nimport AppKit\n#endif\n\n" &
    "@_silgen_name(\"stack_model\") private func stackModel() -> UnsafePointer<CChar>\n\n" &
    "/// The whole screen's model, from one call into the app.\n" &
    "func rootModel() -> " & root.models[0].name & " {\n" &
    "    try! JSONDecoder().decode(" & root.models[0].name & ".self, from: Data(String(cString: stackModel()).utf8))\n}\n"
  result.add "\n" & swiftTheme(theme) & "\n" & themesSupport
  for s in support: result.add "\n" & s
  if shapes.anyIt(uses(@[it.body], "picker")): result.add "\n" & pickerSupport
  for s in shapes: result.add "\n" & swiftui(s, rules, mods)

template exportModel*(model: untyped) =
  ## Exports stack_model(), which returns `model` (an expression giving the root component's model) as JSON.
  ## The string stays valid until the next call.
  proc stackModel(): cstring {.exportc: "stack_model".} =
    var json {.global.}: string
    json = $(%model)
    cstring(json)
