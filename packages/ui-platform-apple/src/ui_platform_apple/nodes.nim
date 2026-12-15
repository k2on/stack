## Views drawn as they come: the core's view model is the screen's View, and NodeView draws each kind with its
## primitive's SwiftUI and each modifier with the modifier's, their props read from the node. The simplest way to
## show any app, as the web platform does with HTML; a component's shape (swiftui) gives Swift of its own instead.
import std/[sequtils, strutils]
import swift

const nodeSupport* = staticRead("node.swift")
  ## Node and NodeModifier, read from the core's bytes.

proc nodeView*(rules: openArray[SwiftRule], mods: openArray[SwiftModifier],
               primitiveProps, modifierProps: openArray[(string, seq[string])]): string =
  ## NodeView, which draws a Node by its kind, and NodeModifier.apply, from the rules and the props each kind has.
  proc propsFor(table: openArray[(string, seq[string])], kind, owner: string): Props =
    for (k, names) in table:
      if k == kind: return names.mapIt((it, owner & ".prop(" & swiftString(it) & ")"))
  let children = "ForEach(Array(node.children.enumerated()), id: \\.offset) { NodeView(node: $0.element) }"
  result = "/// Draws a view the core gives, by its kind, then its modifiers.\nstruct NodeView: View {\n" &
    "    let node: Node\n    @Environment(Core.self) private var core\n\n" &
    "    var body: some View {\n        if node.modifiers.isEmpty {\n            content\n        } else {\n" &
    "            node.modifiers.reduce(AnyView(content)) { $1.apply($0) }\n        }\n    }\n\n" &
    "    @ViewBuilder private var content: some View {\n        switch node.kind {\n"
  for r in rules:
    result.add "        case " & swiftString(r.kind) & ":\n" &
      r.swift(propsFor(primitiveProps, r.kind, "node"), children).indent(12) & "\n"
  result.add "        default:\n            EmptyView()\n        }\n    }\n}\n\n" &
    "extension NodeModifier {\n    /// The view with this modifier.\n" &
    "    func apply(_ view: AnyView) -> AnyView {\n        switch name {\n"
  for m in mods:
    let props = propsFor(modifierProps, m.name, "self")
    var call = m.swift(props)
    if call == "": call = "." & m.name & "(" & props.mapIt(it[1]).join(", ") & ")"
    result.add "        case " & swiftString(m.name) & ":\n            AnyView(view" & call & ")\n"
  result.add "        default:\n            view\n        }\n    }\n}\n"
