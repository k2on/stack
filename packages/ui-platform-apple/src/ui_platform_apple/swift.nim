## What the Apple platform's primitives and modifiers share: Swift literals, props, and the rule types.
import std/[sequtils, strutils]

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

type
  Props* = seq[(string, string)]
    ## Props as Swift expressions: a String or an Int from the model, a literal, or a prop enum's case (.title).
  SwiftView* = proc (props: Props, children: seq[string]): string
    ## The SwiftUI for a primitive, from its props and each child's code (NavigationSplitView puts each somewhere).
  SwiftRule* = tuple[kind: string, swift: SwiftView]
    ## How to draw one kind of view. A package that declares primitives gives a rule for each.
  SwiftModifierCall* = proc (props: Props): string
    ## The SwiftUI modifier call for a modifier, .font(Font(style: .title)).
  SwiftModifier* = tuple[name: string, swift: SwiftModifierCall]
    ## How to apply one modifier; with a call that gives "", it is SwiftUI's own of the same name: .theme(model.name).

proc swiftView*(swift: proc (props: Props, children: string): string {.nimcall.}): SwiftView =
  ## The SwiftView for a primitive that puts its children together, one after another: VStack { a\n b }.
  result = proc (props: Props, children: seq[string]): string =
    swift(props, children.mapIt(it.indent(4)).join("\n"))

proc swiftView*(swift: proc (props: Props, children: seq[string]): string {.nimcall.}): SwiftView = swift

proc prop*(props: Props, name: string, default = "\"\""): string =
  ## The Swift expression for a prop, or default if it wasn't given.
  for (k, v) in props:
    if k == name: return v
  default

proc call*(name: string, children = ""): string =
  ## A SwiftUI view: VStack { children }, or Spacer() with none.
  if children == "": name & "()" else: name & " {\n" & children & "\n}"

proc stackCall*(name, alignment: string, props: Props, children: string): string =
  ## A stack, VStack(alignment: .leading, spacing: 0) { children }: its alignment a case (.leading) or, from the
  ## model, by name (HorizontalAlignment(named:), in vstack.swift); its spacing a number or, from the model,
  ## points(...), in padding.swift; none between the children unless it says (SwiftUI's usual spacing isn't used,
  ## so it matches the web). Centered is left out.
  let (a, s) = (props.prop("alignment", ""), props.prop("spacing", ""))
  var args: seq[string]
  if a.startsWith("."):
    if a != ".center": args.add "alignment: " & a
  elif a != "": args.add "alignment: " & alignment & "(named: " & a & ")"
  args.add "spacing: " & (if s == "": "0" elif s.allCharsInSet(Digits): s else: "points(" & s & ") ?? 0")
  name & (if args.len > 0: "(" & args.join(", ") & ")" else: "") & " {\n" & children & "\n}"

proc themed*(value, typ, label: string): string =
  ## A prop enum's value as the theme's: .title as Font(style: .title), a model's String as
  ## Font(styleNamed: model.x).
  if value.startsWith("."): typ & "(" & label & ": " & value & ")" else: typ & "(" & label & "Named: " & value & ")"
