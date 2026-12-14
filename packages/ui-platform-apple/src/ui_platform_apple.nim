## Renders views as SwiftUI source.
import std/[json, options, sequtils, strutils]
import ui

proc swiftString*(s: string): string =
  ## A Swift string literal.
  result = "\""
  for c in s:
    case c
    of '\\': result.add "\\\\"
    of '"': result.add "\\\""
    of '\n': result.add "\\n"
    of '\r': result.add "\\r"
    of '\t': result.add "\\t"
    of '\0': result.add "\\0"
    of '\1'..'\8', '\11', '\12', '\14'..'\31', '\127': result.add "\\u{" & toHex(ord(c), 2) & "}"
    else: result.add c
  result.add "\""

type SwiftRule* = proc (view: string, props: seq[(string, string)], children: string): Option[string]
  ## The SwiftUI for a primitive, from the props it was given as Swift expressions (a String or an Int) and its
  ## children's code, or none if it isn't this rule's. A package that declares primitives gives a rule for them.

proc prop*(props: seq[(string, string)], name: string): Option[string] =
  ## The Swift expression for a prop, if it was given.
  for (k, v) in props:
    if k == name: return some(v)

proc primitives*(view: string, props: seq[(string, string)], children: string): Option[string] =
  ## ui's own primitives.
  case view
  of "text": some("Text(verbatim: " & props.prop("value").get("\"\"") & ")")
  of "vstack": some("VStack {\n" & children & "\n}")
  of "hstack": some("HStack {\n" & children & "\n}")
  else: none(string)

type SwiftModifier* = proc (name: string, props: seq[(string, string)]): Option[string]
  ## The SwiftUI modifier call for a modifier (".font(.title)"), from its props as Swift expressions, or none if it
  ## isn't this rule's. A prop enum's fixed value comes as its case (.title), else as the String in the model.

proc modifiers*(name: string, props: seq[(string, string)]): Option[string] =
  ## ui's own modifiers.
  case name
  of "font":
    let style = props.prop("style").get(".body")
    some(".font(" & (if style.startsWith("."): style else: ".stack(" & style & ")") & ")")
  of "fontDesign":
    let design = props.prop("design").get(".standard")
    some(".fontDesign(" & (if design == ".standard": ".default" elif design.startsWith("."): design
                           else: ".stack(" & design & ")") & ")")
  else: none(string)

const support* = """
extension Font {
    /// A text style from its name in a model.
    static func stack(_ style: String) -> Font {
        switch style {
        case "largeTitle": return .largeTitle
        case "title": return .title
        case "title2": return .title2
        case "title3": return .title3
        case "headline": return .headline
        case "subheadline": return .subheadline
        case "callout": return .callout
        case "footnote": return .footnote
        case "caption": return .caption
        case "caption2": return .caption2
        default: return .body
        }
    }
}

extension Font.Design {
    /// A font design from its name in a model.
    static func stack(_ design: String) -> Font.Design {
        switch design {
        case "rounded": return .rounded
        case "serif": return .serif
        case "monospaced": return .monospaced
        default: return .default
        }
    }
}
"""
  ## Swift that ui's rules use.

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

proc swiftBody(sw: Swift, n: ShapeNode, model: string, depth: int): string =
  case n.kind
  of skView:
    result = swiftFor(sw.rules, n.view, swiftProps(n.props, model),
                      n.children.mapIt(swiftBody(sw, it, model, depth + 1)))
    for m in n.modifiers: result.add "\n    " & swiftModifier(sw.mods, m.name, swiftProps(m.props, model))
  of skIf:
    var s = "if " & model & "." & n.cond & " {\n" & swiftBody(sw, n.then, model, depth)
    if n.otherwise.len > 0: s.add "\n} else {\n" & swiftBody(sw, n.otherwise, model, depth)
    result = s & "\n}"
  of skFor:
    let item = "item" & $depth
    result = "ForEach(Array(" & model & "." & n.list & ".enumerated()), id: \\.offset) { _, " & item & " in\n" &
      swiftBody(sw, n.body, item, depth + 1) & "\n}"
  of skChild:
    result = n.component[0].toUpperAscii & n.component[1 .. ^1] & "View(model: " & model & "." & n.slot & ")"
    for m in n.modifiers: result.add "\n    " & swiftModifier(sw.mods, m.name, swiftProps(m.props, model))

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

proc swiftApp*(root: Shape, shapes: openArray[Shape], rules: openArray[SwiftRule] = [SwiftRule(primitives)],
               mods: openArray[SwiftModifier] = [SwiftModifier(modifiers)], support: openArray[string] = [support]): string =
  ## One Swift file for a screen: every component, and rootModel(), which makes the single call into the app.
  result = "// Generated by ui_platform_apple.\nimport Foundation\nimport SwiftUI\n\n" &
    "@_silgen_name(\"stack_model\") private func stackModel() -> UnsafePointer<CChar>\n\n" &
    "/// The whole screen's model, from one call into the app.\n" &
    "func rootModel() -> " & root.models[0].name & " {\n" &
    "    try! JSONDecoder().decode(" & root.models[0].name & ".self, from: Data(String(cString: stackModel()).utf8))\n}\n"
  for s in support: result.add "\n" & s
  for s in shapes: result.add "\n" & swiftui(s, rules, mods)

template exportModel*(model: untyped) =
  ## Exports stack_model(), which returns `model` (an expression giving the root component's model) as JSON.
  ## The string stays valid until the next call.
  proc stackModel(): cstring {.exportc: "stack_model".} =
    var json {.global.}: string
    json = $(%model)
    cstring(json)
