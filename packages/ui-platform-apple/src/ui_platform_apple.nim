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
  of "picker":
    some("Picker(" & props.prop("label").get("\"\"") & ", selection: stackSelection(" &
         props.prop("selection").get("\"\"") & ")) {\n" & children & "\n}\n.pickerStyle(.menu)")
  of "option": some("Text(verbatim: " & props.prop("label").get("\"\"") & ").tag(" & props.prop("value").get("\"\"") & ")")
  else: none(string)

type SwiftModifier* = proc (name: string, props: seq[(string, string)]): Option[string]
  ## The SwiftUI modifier call for a modifier (".font(.title)"), from its props as Swift expressions, or none if it
  ## isn't this rule's. A prop enum's fixed value comes as its case (.title), else as the String in the model.

proc themed(value, typ: string): string =
  ## A prop enum's value as the theme's: .title as .stack(.title), a model's String as .stack(named: model.x).
  if value.startsWith("."): typ & ".stack(" & value & ")" else: typ & ".stack(named: " & value & ")"

proc modifiers*(name: string, props: seq[(string, string)]): Option[string] =
  ## ui's own modifiers. Fonts and colors come from the theme (see `swiftTheme`).
  case name
  of "font": some(".font(" & themed(props.prop("style").get(".body"), "Font") & ")")
  of "fontDesign":
    let design = props.prop("design").get(".sansSerif")
    some(".fontDesign(" & (if design == ".sansSerif": ".default" elif design.startsWith("."): design
                           else: "Font.Design.stack(named: " & design & ")") & ")")
  of "foregroundStyle": some(".foregroundStyle(" & themed(props.prop("color").get(".primary"), "Color") & ")")
  of "background": some(".background(" & themed(props.prop("color").get(".surface"), "Color") & ")")
  else: none(string)

const support* = """
#if canImport(UIKit)
private typealias PlatformColor = UIColor
#else
private typealias PlatformColor = NSColor
#endif

/// Colors by role, which the theme fills in.
enum StackColor: Int {
    case primary, secondary, accent, surface

    init(named name: String) {
        switch name {
        case "secondary": self = .secondary
        case "accent": self = .accent
        case "surface": self = .surface
        default: self = .primary
        }
    }
}

/// One theme: its colors (0xrrggbb, by StackColor) in light and dark mode, its font design, and the text styles
/// it changes. A theme that doesn't adapt has a colorScheme, so system controls match it.
struct StackTokens: Sendable {
    let light: [UInt32]
    let dark: [UInt32]
    let colorScheme: ColorScheme?
    let design: Font.Design
    let typography: [Font.TextStyle: (face: String, size: CGFloat, weight: Int)]
}

extension StackTheme {
    /// The theme in use, which colors and fonts read as they resolve. StackThemeRoot sets it.
    nonisolated(unsafe) private(set) static var current = all[defaultName]!

    fileprivate static func use(_ name: String) -> StackTokens {
        current = all[name] ?? all[defaultName]!
        return current
    }
}

private extension PlatformColor {
    convenience init(stackRGB c: UInt32) {
        self.init(red: CGFloat(c >> 16 & 255) / 255, green: CGFloat(c >> 8 & 255) / 255,
                  blue: CGFloat(c & 255) / 255, alpha: 1)
    }
}

extension Color {
    /// A theme color. It resolves as it draws, so it follows light and dark mode live.
    static func stack(_ role: StackColor) -> Color {
        #if canImport(UIKit)
        Color(UIColor { traits in
            let t = StackTheme.current
            return UIColor(stackRGB: (traits.userInterfaceStyle == .dark ? t.dark : t.light)[role.rawValue])
        })
        #else
        Color(NSColor(name: nil) { appearance in
            let t = StackTheme.current
            let dark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(stackRGB: (dark ? t.dark : t.light)[role.rawValue])
        })
        #endif
    }

    /// A theme color from its role's name in a model.
    static func stack(named name: String) -> Color { stack(StackColor(named: name)) }
}

extension Font {
    /// A text style as the theme has it. A face scales with the reader's text size; a size in the system font is
    /// fixed.
    static func stack(_ style: Font.TextStyle) -> Font {
        guard let t = StackTheme.current.typography[style] else { return .system(style) }
        var font: Font = !t.face.isEmpty ? .custom(t.face, size: t.size, relativeTo: style)
            : t.size > 0 ? .system(size: t.size) : .system(style)
        if t.weight > 0 {
            let weights: [Font.Weight] = [.ultraLight, .thin, .light, .regular, .medium, .semibold, .bold, .heavy, .black]
            font = font.weight(weights[min(max(t.weight / 100, 1), 9) - 1])
        }
        return font
    }

    /// A text style from its name in a model.
    static func stack(named style: String) -> Font {
        let styles: [String: Font.TextStyle] = [
            "largeTitle": .largeTitle, "title": .title, "title2": .title2, "title3": .title3, "headline": .headline,
            "subheadline": .subheadline, "callout": .callout, "footnote": .footnote, "caption": .caption,
            "caption2": .caption2]
        return stack(styles[style] ?? .body)
    }
}

extension Font.Design {
    /// A font design from its name in a model.
    static func stack(named design: String) -> Font.Design {
        switch design {
        case "rounded": return .rounded
        case "serif": return .serif
        case "monospaced": return .monospaced
        default: return .default
        }
    }
}

/// The app's root: the named theme's colors and font design for everything inside, rebuilt once when the name
/// changes. The name is the app's state, from rootTheme() for a switchable theme. Light and dark mode need no
/// rebuild, as the colors resolve as they draw.
struct StackThemeRoot<Content: View>: View {
    private let selected: String
    private let content: () -> Content

    init(theme: String = StackTheme.defaultName, @ViewBuilder content: @escaping () -> Content) {
        selected = theme
        self.content = content
    }

    var body: some View {
        let tokens = StackTheme.use(selected)
        content()
            .foregroundStyle(Color.stack(.primary))
            .tint(Color.stack(.accent))
            .fontDesign(tokens.design)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.stack(.surface))
            .preferredColorScheme(tokens.colorScheme)
            .id(selected)
    }
}
"""
  ## Swift that ui's rules use, with `swiftTheme` for the themes.

proc swiftDesign(d: FontDesign): string =
  case d
  of sansSerif: ".default"
  else: "." & $d

proc pointSize(style: TextStyle): int =
  ## Apple's default size for a style, for a face given no size.
  case style
  of largeTitle: 34
  of title: 28
  of title2: 22
  of title3: 20
  of headline, body: 17
  of subheadline: 15
  of callout: 16
  of footnote: 13
  of caption: 12
  of caption2: 11

proc swiftTokens(t: Theme): string =
  proc colors(p: Palette): string =
    "[" & toSeq(ColorRole).mapIt("0x" & toHex(rgb(p.colorOf(it)), 6)).join(", ") & "]"
  var typography: seq[string]
  for style in TextStyle:
    if t.typography.anyIt(it[0] == style):
      let tok = t.typeToken(style)
      let size = if tok.size > 0: tok.size elif tok.face != "": pointSize(style) else: 0
      typography.add "." & $style & ": (face: " & swiftString(tok.face) & ", size: " & $size & ", weight: " &
        $tok.weight & ")"
  "StackTokens(\n" &
    "            light: " & colors(t.light) & ",\n" &
    "            dark: " & colors(t.dark) & ",\n" &
    "            colorScheme: " & (if t.adapts: "nil" elif t.isDark: ".dark" else: ".light") & ",\n" &
    "            design: " & swiftDesign(t.design) & ",\n" &
    "            typography: [" & (if typography.len == 0: ":" else: typography.join(", ")) & "])"

proc swiftTheme*(themes: Themes): string =
  ## The themes as Swift: every one is compiled in, by name.
  check(themes)
  result = "/// The app's themes, by name.\nenum StackTheme {\n" &
    "    static let defaultName = " & swiftString(themes.default.name) & "\n" &
    "    static let all: [String: StackTokens] = [\n"
  result.add all(themes).mapIt("        " & swiftString(it.name) & ": " & swiftTokens(it)).join(",\n")
  result.add "\n    ]\n}\n"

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

const selectionSupport = """
@_silgen_name("stack_selection") private func stackSelectionValue(_ name: UnsafePointer<CChar>) -> UnsafePointer<CChar>
@_silgen_name("stack_select") private func stackSelect(_ name: UnsafePointer<CChar>, _ value: UnsafePointer<CChar>)

/// What a picker chooses, by name: read from the app, and set by sending the app a message (see exportSelections).
func stackSelection(_ name: String) -> Binding<String> {
    Binding(get: { String(cString: stackSelectionValue(name)) }, set: { stackSelect(name, $0) })
}
"""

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
  ## the app. Wrap the root view in StackThemeRoot { ... } for the theme; for a switchable one, in
  ## StackThemeRoot(theme: rootTheme()) { ... }, with the app exporting the name (see `exportTheme`).
  result = "// Generated by ui_platform_apple.\nimport Foundation\nimport SwiftUI\n#if canImport(UIKit)\nimport UIKit\n#else\nimport AppKit\n#endif\n\n" &
    "@_silgen_name(\"stack_model\") private func stackModel() -> UnsafePointer<CChar>\n\n" &
    "/// The whole screen's model, from one call into the app.\n" &
    "func rootModel() -> " & root.models[0].name & " {\n" &
    "    try! JSONDecoder().decode(" & root.models[0].name & ".self, from: Data(String(cString: stackModel()).utf8))\n}\n"
  if theme.options.len > 0:
    result.add "\n@_silgen_name(\"stack_theme\") private func stackTheme() -> UnsafePointer<CChar>\n\n" &
      "/// The name of the theme in use, from the app's state.\n" &
      "func rootTheme() -> String { String(cString: stackTheme()) }\n"
  result.add "\n" & swiftTheme(theme)
  for s in support: result.add "\n" & s
  if shapes.anyIt(uses(@[it.body], "picker")): result.add "\n" & selectionSupport
  for s in shapes: result.add "\n" & swiftui(s, rules, mods)

template exportModel*(model: untyped) =
  ## Exports stack_model(), which returns `model` (an expression giving the root component's model) as JSON.
  ## The string stays valid until the next call.
  proc stackModel(): cstring {.exportc: "stack_model".} =
    var json {.global.}: string
    json = $(%model)
    cstring(json)

template exportTheme*(name: untyped) =
  ## Exports stack_theme(), which returns `name` (an expression giving the name of the theme in use, from the
  ## app's state; "" for the default) for a switchable theme. The string stays valid until the next call.
  proc stackThemeName(): cstring {.exportc: "stack_theme".} =
    var s {.global.}: string
    s = name
    cstring(s)

template exportSelections*(get, select: untyped) =
  ## Exports what pickers need: stack_selection(name), the current value of what a picker chooses (`get`, a proc
  ## from its name to the value), and stack_select(name, value), which sets it (`select`, a proc from the name and
  ## the value, which sends the app the message). The string stays valid until the next call.
  proc stackSelectionValue(name: cstring): cstring {.exportc: "stack_selection".} =
    var s {.global.}: string
    s = get($name)
    cstring(s)
  proc stackSelectSwift(name, value: cstring) {.exportc: "stack_select".} = select($name, $value)
