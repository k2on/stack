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
  SwiftModifierCall* = proc (props: Props, children: seq[string]): string
    ## The SwiftUI modifier call for a modifier, .themeFont(.title), from its props and each of the views
    ## it is given (a toolbar's items).
  SwiftModifier* = tuple[name: string, swift: SwiftModifierCall]
  SwiftEnum* = tuple[name, swift: string, renamed: seq[(string, string)]]
    ## A prop enum's SwiftUI type: its values are the type's of the same name (.leading), but for those renamed
    ## (sansSerif is .default). A value from the model is read as the type (see swiftui), so views use it as it is.
    ## How to apply one modifier; with a call that gives "", it is SwiftUI's own of the same name: .theme(model.name).

proc swiftView*(swift: proc (props: Props, children: string): string {.nimcall.}): SwiftView =
  ## The SwiftView for a primitive that puts its children together, one after another: VStack { a\n b }.
  result = proc (props: Props, children: seq[string]): string =
    swift(props, children.mapIt(it.indent(4)).join("\n"))

proc swiftView*(swift: proc (props: Props, children: seq[string]): string {.nimcall.}): SwiftView = swift

proc swiftModifierCall*(swift: proc (props: Props): string {.nimcall.}): SwiftModifierCall =
  ## The call for a modifier with props only.
  result = proc (props: Props, children: seq[string]): string = swift(props)

proc swiftModifierCall*(swift: proc (props: Props, children: seq[string]): string {.nimcall.}): SwiftModifierCall =
  swift

const nothing* = "<nothing>"
  ## What a modifier's swift gives for no Swift at all, as an annotation for tools (ui's screenshot of a window):
  ## "" is SwiftUI's own of the same name.

proc prop*(props: Props, name: string, default = "\"\""): string =
  ## The Swift expression for a prop, or default if it wasn't given.
  for (k, v) in props:
    if k == name: return v
  default

proc call*(name: string, children = ""): string =
  ## A SwiftUI view: VStack { children }, or Spacer() with none.
  if children == "": name & "()" else: name & " {\n" & children & "\n}"

proc stackCall*(name: string, props: Props, children: string): string =
  ## A stack, VStack(alignment: .leading, spacing: 0) { children }: its alignment and spacing as given, or from
  ## the model; none between the children unless it says (SwiftUI's usual spacing isn't used, so it matches the
  ## web). Centered is left out.
  let (a, s) = (props.prop("alignment", ""), props.prop("spacing", ""))
  var args: seq[string]
  if a notin ["", ".center"]: args.add "alignment: " & a
  args.add "spacing: " & (if s == "": "0" else: s)
  name & (if args.len > 0: "(" & args.join(", ") & ")" else: "") & " {\n" & children & "\n}"

proc themed*(value, typ, label: string): string =
  ## A prop enum's value as the theme's: .accent, or a model's, as ThemeColor(role: .accent).
  typ & "(" & label & ": " & value & ")"
