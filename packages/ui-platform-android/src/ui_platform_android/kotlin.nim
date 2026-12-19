## What the Android platform's primitives and modifiers share: Kotlin literals, props, and the rule types. A view's
## modifiers become what Compose has for them, as someone writing it would: its composable's own parameters where
## it has them (a Text's style and color), one Modifier chain, outside in, for the rest, and the screen's top app bar
## for a title and a toolbar.
import std/[sequtils, strutils]

proc kotlinString*(s: string): string =
  ## A Kotlin string literal.
  result = "\""
  for c in s:
    case c
    of '\\': result.add "\\\\"
    of '"': result.add "\\\""
    of '$': result.add "\\$"
    of '\n': result.add "\\n"
    of '\r': result.add "\\r"
    of '\t': result.add "\\t"
    of '\0'..'\8', '\11', '\12', '\14'..'\31', '\127': result.add "\\u" & toHex(ord(c), 4)
    else: result.add c
  result.add "\""

type
  Props* = seq[(string, string)]
    ## Props as Kotlin expressions: a String from the model, a literal, or a prop enum's value as .value (.title),
    ## which the rule that reads it turns into Compose's.
  Env* = seq[(string, string)]
    ## What a view's modifiers give it and everything inside, as SwiftUI's environment does: a text style, a
    ## content color, a font family, a button's, a toggle's or a picker's style, labels hidden; and what a
    ## primitive tells its children (sidebar, inside a sidebar).
  Choice* = object
    ## A picker's option, as Kotlin expressions: one the view gives, or one per item of a list (list and item).
    value*, label*, symbol*: string
    list*, item*: string
  Bars* = object
    ## A title and toolbar items not yet placed in a top app bar, from .navigationTitle and .toolbar: the screen's
    ## bar, a split view's pane's, places them.
    title*: string
    actions*: seq[string]
  ComposeView* = object
    ## What a primitive's rule is given: its props, and its own modifiers' as <modifier>.<prop>, each child's code, a picker's choices, its Modifier chain
    ## ("" for none), the environment, its children's bars, and a name of its own for any state it remembers.
    props*: Props
    children*: seq[string]
    choices*: seq[Choice]
    modifier*: string
    env*: Env
    bars*: seq[Bars]
    name*: string
  KotlinView* = proc (v: ComposeView): string
    ## The Compose for a primitive.
  KotlinRule* = tuple[kind: string, kotlin: KotlinView, takes: seq[string], gives: Env]
    ## How to draw one kind of view, which of the environment's values it uses itself (a Text its style), so its
    ## children don't, and what it tells them. A kind "component:<name>" draws that component's calls its own way,
    ## or as any other with "".
  AppliedKind* = enum
    element,  ## a Modifier: padding(16.dp)
    inherit,  ## an environment value: style, for the view and everything inside it
    title,    ## the screen's title
    actions,  ## the screen's toolbar items
    none      ## nothing: an annotation for tools
  Applied* = object
    kind*: AppliedKind
    code*: string            ## the Modifier, the value or the title
    key*: string             ## the environment's key
    items*: seq[string]      ## the toolbar's items
  KotlinModifierCall* = proc (props: Props, children: seq[string]): Applied
  KotlinModifier* = tuple[name: string, kotlin: KotlinModifierCall]

proc kotlinModifierCall*(kotlin: proc (props: Props): Applied {.nimcall.}): KotlinModifierCall =
  ## The call for a modifier with props only.
  result = proc (props: Props, children: seq[string]): Applied = kotlin(props)

proc kotlinModifierCall*(kotlin: proc (props: Props, children: seq[string]): Applied {.nimcall.}): KotlinModifierCall =
  kotlin

proc modifier*(code: string): Applied = Applied(kind: element, code: code)
  ## A Modifier: padding(16.dp).
proc inherited*(key, value: string): Applied = Applied(kind: inherit, key: key, code: value)
  ## A value for the view and everything inside it.

proc prop*(props: Props, name: string, default = "\"\""): string =
  ## The Kotlin expression for a prop, or default if it wasn't given.
  for (k, v) in props:
    if k == name: return v
  default

proc given*(props: Props, name: string): bool = props.prop(name, "") notin ["", "\"\""]
  ## Whether the prop was given, and isn't "".

proc get*(env: Env, key: string, default = ""): string =
  ## The environment's value for the key, or default.
  for (k, v) in env:
    if k == key: return v
  default

proc literal*(value: string): string =
  ## A prop enum's value given in the view, .title as title; "" for one from the model.
  if value.startsWith("."): value[1 .. ^1] else: ""

proc fromModel*(value, name: string): string =
  ## A prop enum's value from the model, which Android doesn't take yet: its values are Compose's own types.
  raise newException(ValueError, name & " is given in the view on Android, not from the model: " & value)

proc trailing*(head, body: string): string =
  ## A call with a trailing lambda: Column { body }, or head() with nothing in it.
  let head = if head.endsWith("()"): head[0 .. ^3] else: head
  if body.strip == "": head & "()" else: head & " {\n" & body.indent(4) & "\n}"

proc call*(name: string, args: openArray[string]): string =
  ## A call with its arguments, on a line, or a line each with a trailing comma when they're long.
  let args = args.filterIt(it != "")
  let line = name & "(" & args.join(", ") & ")"
  if line.len <= 100 and not args.anyIt('\n' in it): line
  else: name & "(\n" & args.mapIt((it & ",").indent(4)).join("\n") & "\n)"

proc arg*(name, value: string): string = (if value == "": "" else: name & " = " & value)
  ## A named argument, or "" with no value.

proc dp*(value: string): string = value & ".dp"
  ## A length in dp: 16.dp, or a model's, model.spacing.dp.

proc isInfinity*(value: string): bool = value in ["infinity", $int.high]
  ## Whether a length is ui's infinity.

const nothing* = Applied(kind: none)

proc textStyle*(style: string): string =
  ## A text style as Material's type scale has it: the nearest of its styles to Apple's.
  let t = case style
    of "largeTitle": "headlineLarge"
    of "title": "headlineMedium"
    of "title2", "title3": "titleLarge"
    of "headline": "titleMedium"
    of "subheadline": "bodyMedium"
    of "body", "callout": "bodyLarge"
    of "footnote", "caption": "bodySmall"
    of "caption2": "labelSmall"
    else: "bodyLarge"
  "MaterialTheme.typography." & t

proc colorRole*(role: string): string =
  ## A color role as Material's color scheme has it.
  let c = case role
    of "primary": "onSurface"
    of "secondary": "onSurfaceVariant"
    of "accent": "primary"
    of "surface": "surface"
    of "separator": "outlineVariant"
    of "secondarySurface", "bar": "surfaceContainer"
    of "selection": "secondaryContainer"
    else: "onSurface"
  "MaterialTheme.colorScheme." & c

proc alignment*(value: string): string =
  ## An Alignment given in the view, as Compose's: .topLeading is Alignment.TopStart.
  let a = case value.literal
    of "topLeading": "TopStart"
    of "top": "TopCenter"
    of "topTrailing": "TopEnd"
    of "leading": "CenterStart"
    of "trailing": "CenterEnd"
    of "bottomLeading": "BottomStart"
    of "bottom": "BottomCenter"
    of "bottomTrailing": "BottomEnd"
    of "center", "": "Center"
    else: fromModel(value, "an alignment")
  "Alignment." & a

proc horizontal*(value: string): string =
  ## The horizontal part of an alignment, or a HorizontalAlignment: Alignment.Start.
  let v = value.literal
  if v == "" and value != "": return fromModel(value, "an alignment")
  if v.endsWith("eading") : "Alignment.Start" elif v.endsWith("railing"): "Alignment.End"
  else: "Alignment.CenterHorizontally"

proc vertical*(value: string): string =
  ## The vertical part of an alignment, or a VerticalAlignment: Alignment.Top.
  let v = value.literal
  if v == "" and value != "": return fromModel(value, "an alignment")
  if v.startsWith("top"): "Alignment.Top" elif v.startsWith("bottom"): "Alignment.Bottom"
  else: "Alignment.CenterVertically"

proc content*(v: ComposeView): string = v.children.filterIt(it != "").join("\n")
  ## The children's code, one after another.

proc lambda*(code: string): string =
  ## A lambda of the code: { Text("Wi-Fi") } on a line, or longer code on lines of its own.
  if '\n' notin code and code.len <= 60: "{ " & code & " }" else: "{\n" & code.indent(4) & "\n}"

proc isLiteral*(value: string): bool = value.startsWith("\"")
  ## Whether a String is a literal, given in the view, not the model's.

proc equals*(a, b: string): string =
  ## a == b, or for two literals, true or false.
  if a.isLiteral and b.isLiteral: $(a == b) else: a & " == " & b
