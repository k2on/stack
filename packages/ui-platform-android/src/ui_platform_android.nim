## Renders views as Jetpack Compose source, in Material 3: components become model classes and composable functions
## (compose); the app around them is the router's (router_platform_android). Each primitive and modifier is a file in
## ui_platform_android/primitives or ui_platform_android/modifiers, named as in ui, with the Kotlin it needs beside
## it (image.kt). The code is written as someone would write it by hand: a modifier is its composable's own
## parameter where it has one (a Text's style), else one Modifier chain, outside in, and a title or a toolbar is the
## screen's top app bar's. Views are drawn as Material draws them, in its light or dark color scheme: themes aren't
## drawn yet.
import std/[algorithm, sequtils, strutils]
import ui
import ui_platform_android/[kotlin, core]
export kotlin, core

importFolder("ui_platform_android/primitives")
importFolder("ui_platform_android/modifiers")

let rules*: seq[KotlinRule] = eachFile("ui_platform_android/primitives",
  (kind, KotlinView(file.kotlin), when compiles(file.takes): file.takes else: newSeq[string](),
   when compiles(file.gives): file.gives else: newSeq[(string, string)]()))
  ## How ui's primitives are drawn.
let modifiers*: seq[KotlinModifier] = eachFile("ui_platform_android/modifiers", (kind, kotlinModifierCall(file.kotlin)))
  ## How ui's modifiers apply.

const support*: seq[(string, string)] = (eachFile("ui_platform_android/primitives", (kind, sibling(".kt"))) &
    eachFile("ui_platform_android/modifiers", (kind, sibling(".kt")))).filterIt(it[1] != "")
  ## Kotlin that ui's primitives and modifiers use, a file each: its kind, and its text.

proc rule(rules: openArray[KotlinRule], kind: string): (bool, KotlinRule) =
  for r in rules:
    if r.kind == kind: return (true, r)

proc applied(mods: openArray[KotlinModifier], name: string, props: Props, children: seq[string]): Applied =
  for m in mods:
    if m.name == name: return m.kotlin(props, children)
  raise newException(ValueError, "no Kotlin for the modifier " & name)

proc kotlinType(f: ModelField): string =
  case f.kind
  of fkText: "String"
  of fkInt: "Int"
  of fkBool: "Boolean"
  of fkList: "List<" & f.model & ">"
  of fkModel: f.model

proc reads(f: ModelField): string =
  ## The Kotlin that reads the field from a Reader, r. A prop enum's value is its name, a String.
  case f.kind
  of fkText: "r.string()"
  of fkInt: "r.int()"
  of fkBool: "r.bool()"
  of fkList: "r.list { " & f.model & "(r) }"
  of fkModel: f.model & "(r)"

type Kotlin = ref object
  rules: seq[KotlinRule]
  mods: seq[KotlinModifier]
  names: int  # the state names given out, in the component

proc kotlinProps(props: seq[ShapeProp], model: string): Props =
  props.mapIt((it.name, if it.field != "": model & "." & it.field
                        elif it.typ == "int": it.literal
                        elif it.typ == "string": kotlinString(it.literal)
                        else: "." & it.literal))

proc kotlinValue(p: ShapeProp, model: string): string =
  ## A prop as a model's field holds it, a String for a prop enum's value, as a parent gives it to its child's model.
  if p.field != "": model & "." & p.field
  elif p.typ == "int": p.literal
  else: kotlinString(p.literal)

proc chain(base: string, elements: seq[string]): string =
  ## A Modifier chain, outside in: the first of elements is the innermost, as SwiftUI's modifiers are written.
  if elements.len == 0: return (if base == "modifier": "modifier" else: "")
  let calls = elements.reversed.mapIt("." & it)
  let line = base & calls.join
  if line.len <= 80: line else: base & "\n" & calls.join("\n").indent(4)

proc provided(env: Env, code: string): string =
  ## The code with the environment's text style and content color provided, for a component or a slot, whose
  ## own code reads them where it's drawn.
  result = code
  let (style, family, color) = (env.get("style"), env.get("fontFamily"), env.get("color"))
  if style != "" or family != "":
    let s = (if style == "": "LocalTextStyle.current" else: style) &
            (if family == "": "" else: ".copy(fontFamily = " & family & ")")
    result = trailing("ProvideTextStyle(" & s & ")", result)
  if color != "": result = trailing("CompositionLocalProvider(LocalContentColor provides " & color & ")", result)

proc body(k: Kotlin, n: ShapeNode, model: string, env: Env, root = false): (string, Bars)

proc body(k: Kotlin, nodes: seq[ShapeNode], model: string, env: Env): (string, seq[Bars]) =
  var codes: seq[string]
  var bars: seq[Bars]
  for n in nodes:
    let (c, b) = k.body(n, model, env)
    codes.add c
    bars.add b
  (codes.join("\n"), bars)

proc merged(bars: varargs[Bars]): Bars =
  for b in bars:
    if result.title == "": result.title = b.title
    result.actions.add b.actions

proc choices(k: Kotlin, nodes: seq[ShapeNode], model: string): seq[Choice] =
  ## A picker's options, each given in the view or one per item of a list.
  for n in nodes:
    if n.kind == skView and n.view == "option":
      let p = kotlinProps(n.props, model)
      result.add Choice(value: p.prop("value"), label: p.prop("label"), symbol: p.prop("systemImage", ""))
    elif n.kind == skFor and n.body.len == 1:
      let item = "item" & $(k.names + 1)
      for c in k.choices(n.body, item):
        var c = c
        (c.list, c.item) = (model & "." & n.list, item)
        result.add c
    else:
      raise newException(ValueError, "a picker's options are option(...) or a loop of them, on Android")

proc body(k: Kotlin, n: ShapeNode, model: string, env: Env, root = false): (string, Bars) =
  ## The node's code, and the title and toolbar items in it not yet placed.
  var own: Env
  var elements: seq[string]
  var bars: Bars
  for m in n.modifiers:
    let a = applied(k.mods, m.name, kotlinProps(m.props, model),
                    m.children.mapIt(k.body(it, model, env)[0]))
    case a.kind
    of element: elements.add a.code
    of inherit:
      if own.get(a.key) == "": own.add (a.key, a.code)
    of title:
      if bars.title == "": bars.title = a.code
    of actions: bars.actions.add a.items
    of none: discard
  let env = own & env
  let base = if root: "modifier" else: "Modifier"
  case n.kind
  of skView:
    let (found, r) = k.rules.rule(n.view)
    if not found: raise newException(ValueError, "no Kotlin for " & n.view)
    let inside = r.gives & env.filterIt(it[0] notin r.takes)
    var children: seq[string]
    var childBars: seq[Bars]
    for c in n.children:
      let (code, b) = k.body(c, model, inside)
      children.add code
      childBars.add b
    # its own modifiers' props too, as <modifier>.<prop> (a picker's pickerStyle.style)
    var props = kotlinProps(n.props, model)
    for m in n.modifiers:
      for (name, value) in kotlinProps(m.props, model): props.add (m.name & "." & name, value)
    var v = ComposeView(props: props, modifier: chain(base, elements), env: env, bars: childBars,
                        children: children)
    if n.view == "picker":
      v.choices = k.choices(n.children, model)
      inc k.names
      v.name = "expanded" & (if k.names > 1: $k.names else: "")
    result = (r.kotlin(v), if "bars" in r.takes: bars else: merged(@[bars] & childBars))
  of skIf:
    var (code, b) = k.body(n.then, model, env)
    var s = "if (" & model & "." & n.cond & ") {\n" & code.indent(4) & "\n}"
    var all = @[bars] & b
    if n.otherwise.len == 1 and n.otherwise[0].kind == skIf and n.otherwise[0].modifiers.len == 0:
      let (more, mb) = k.body(n.otherwise[0], model, env)
      s.add " else " & more
      all.add mb
    elif n.otherwise.len > 0:
      let (other, ob) = k.body(n.otherwise, model, env)
      s.add " else {\n" & other.indent(4) & "\n}"
      all.add ob
    result = (s, merged(all))
  of skFor:
    inc k.names
    let item = "item" & $k.names
    let (code, b) = k.body(n.body, item, env)
    result = ("for (" & item & " in " & model & "." & n.list & ") {\n" & code.indent(4) & "\n}", merged(@[bars] & b))
  of skChild:
    let (found, r) = k.rules.rule("component:" & n.component)
    var slots: seq[string]
    var all = @[bars]
    for v in n.slotViews:
      let (c, b) = k.body(v, model, env)
      slots.add c
      all.add b
    let childModel = if n.slot == ".": model
                     elif n.slot != "": model & "." & n.slot
                     else: n.component[0].toUpperAscii & n.component[1 .. ^1] & "Model(" &
                           n.args.mapIt(it.name & " = " & kotlinValue(it, model)).join(", ") & ")"
    var code = ""
    if found:
      code = r.kotlin(ComposeView(props: @[("model", childModel)], children: slots,
                                  modifier: chain(base, elements), env: env))
    if code == "":
      let name = n.component[0].toUpperAscii & n.component[1 .. ^1] & "View"
      let m = chain(base, elements)
      var args = @[childModel, arg("modifier", m)]
      for i in 0 ..< slots.len - 1: args.add n.slotNames[i] & " = {\n" & slots[i].indent(4) & "\n}"
      code = if slots.len == 0: call(name, args) else: trailing(call(name, args), slots[^1])
      code = provided(env, code)
    result = (code, merged(all))
  of skSlot:
    let m = chain(base, elements)
    let code = if m == "": n.slotName & "()" else: trailing("Box(" & m & ")", n.slotName & "()")
    result = (provided(env, code), bars)

proc title*(shape: Shape, model: string): string =
  ## The title a component gives the screen it's on (its .navigationTitle), as Kotlin; "" for none.
  for m in shape.body.modifiers:
    if m.name == "navigationTitle":
      return kotlinProps(m.props, model).prop("title")

proc kotlinView*(shape: Shape, rules: openArray[KotlinRule] = rules,
                 mods: openArray[KotlinModifier] = modifiers): string =
  ## The component's composable, which shows its model.
  let k = Kotlin(rules: @rules, mods: @mods)
  let typeName = if shape.typeName != "": shape.typeName else: shape.name[0].toUpperAscii & shape.name[1 .. ^1]
  var (code, _) = k.body(shape.body, "model", @[], root = true)
  # a view whose parts send the core messages (a picker's core.set) has the core
  if "core." in code: code = "val core = LocalCore.current\n" & code
  var params = @["model: " & shape.models[0].name, "modifier: Modifier = Modifier"]
  for s in shape.slots: params.add s & ": @Composable () -> Unit"
  "@Composable\nfun " & typeName & "View(" & params.join(", ") & ") {\n" & code.indent(4) & "\n}\n"

proc kotlinModel*(m: ModelType): string =
  ## A model class, read from the core's view model, or made of its fields by a parent (link(r.path, ...)). An
  ## immutable value: one equal to the one shown is the same, so Compose skips what didn't change, and the core's
  ## next view model redraws only what did.
  if m.fields.len == 0:
    return "@Immutable\nclass " & m.name & "() {\n    constructor(r: Reader) : this()\n" &
      "    override fun equals(other: Any?) = other is " & m.name & "\n    override fun hashCode() = 0\n}\n\n"
  result = "@Immutable\ndata class " & m.name & "(\n"
  for f in m.fields: result.add "    val " & f.name & ": " & kotlinType(f) & ",\n"
  result.add ") {\n    constructor(r: Reader) : this(" & m.fields.mapIt(reads(it)).join(", ") & ")\n}\n\n"

proc compose*(shape: Shape, rules: openArray[KotlinRule] = rules,
              mods: openArray[KotlinModifier] = modifiers, emitted: var seq[string]): string =
  ## The component's model classes not emitted already (a child's model is in its parent's too), and its composable.
  for m in shape.models:
    if m.name notin emitted:
      emitted.add m.name
      result.add kotlinModel(m)
  result.add kotlinView(shape, rules, mods)

proc compose*(shape: Shape, rules: openArray[KotlinRule] = rules,
              mods: openArray[KotlinModifier] = modifiers): string =
  ## The component's model classes and its composable.
  var emitted: seq[string]
  compose(shape, rules, mods, emitted)
