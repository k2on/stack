## Views as data: a kind, typed props and children. Platforms draw each kind their own way.
##
## ui knows no particular view. Packages declare primitives, each a kind of view with props and child views:
##
##   primitive text(value: string): Text          # its own type, which converts to View
##   primitive vstack(children: varargs[View])
##   primitive button(label: View, selection: Option[string], value: Option[string])
##
## Props are string, int, bool or an enum declared with propEnum; Option[...] makes one optional, given by name or
## after the rest. A view holds each as a PropValue of its kind, so a platform reads a number as a number and an
## enum as its value's name (view.intOf("spacing"), view.enumOf("alignment")), and a prop left out isn't there at
## all (view.has("dark")), rather than "". Views follow the props, and a varargs[View] last takes the rest. A primitive is a macro that builds the
## View, so a varargs child list can hold if, case and for:
##   vstack(text("A"), if done: text("✓") else: text("…"), for i in 0 ..< 3: text($i))
## A string prop can be given anything with a `toProp` proc turning it into one (router's routes have one).
##
## Modifiers change a view, and are written as methods on it. Each goes on views of one type, which the compiler
## checks, or on any View:
##
##   modifier Text.font(style: TextStyle)         # text("Docs").font(largeTitle); vstack(...).font(...) won't compile
##   inherited modifier View.fontDesign(design: FontDesign)
##
## An inherited modifier, like SwiftUI's .font or CSS's inherited properties, applies to the view and
## everything inside it, unless a view inside sets its own: vstack(...).fontDesign(monospaced). It goes on any View.
## Each platform says what a modifier does, as for primitives.
import std/[macros, macrocache, options, sequtils, strutils]

type
  PropKind* = enum
    pvAbsent  ## a prop the view wasn't given: what reading one it hasn't gives
    pvText, pvInt, pvBool, pvEnum
  PropValue* = object
    ## A prop's value, of the kind its param declares.
    case kind*: PropKind
    of pvAbsent: discard
    of pvText: text*: string
    of pvInt: number*: int        ## int.high for infinity (frame's)
    of pvBool: flag*: bool
    of pvEnum:
      enumType*: string           ## the propEnum's name, TextStyle
      value*: string              ## its value's name, title
  Modifier* = object
    name*: string
    props*: seq[(string, PropValue)]
    children*: seq[View]  ## the views it is given, as a toolbar's items
    inherited*: bool   ## whether it applies to everything inside the view too, unless something sets its own
    place*: string     ## the named place it fills, as a title or a toolbar, rather than changing how its view
                       ## looks: what draws the window draws it there (see placed); "" for none
  View* = object
    kind*: string
    props*: seq[(string, PropValue)]
    children*: seq[View]
    modifiers*: seq[Modifier]

func `==`*(a, b: PropValue): bool =
  if a.kind != b.kind: return false
  case a.kind
  of pvAbsent: true
  of pvText: a.text == b.text
  of pvInt: a.number == b.number
  of pvBool: a.flag == b.flag
  of pvEnum: a.enumType == b.enumType and a.value == b.value

func `$`*(p: PropValue): string =
  ## The value as text: a string itself, a number (infinity for int.high), true or false, an enum value's name; ""
  ## for none. What a class or a selector spells a value with.
  case p.kind
  of pvAbsent: ""
  of pvText: p.text
  of pvInt: (if p.number == int.high: "infinity" else: $p.number)
  of pvBool: $p.flag
  of pvEnum: p.value

runnableExamples:
  import std/options
  import ui
  # each primitive and modifier has a record of its props, read from a view: a typed view of its PropValues
  let v = vstack(alignment = leading, text("A")).frame(maxWidth = infinity, alignment = topLeading)
  doAssert vstackProps(v) == VstackProps(alignment: some(HorizontalAlignment.leading), spacing: none(int))
  doAssert frameProps(v.modifiers[0]).maxWidth == some(infinity)
  doAssert frameProps(v.modifiers[0]).maxHeight.isNone  # left out: absent, not 0 or ""
  doAssert v.intOf("spacing", 8) == 8 and not v.has("spacing")
  # a prop of the wrong type doesn't compile
  doAssert compiles(vstack(spacing = 4))
  doAssert not compiles(vstack(spacing = "x"))
  doAssert not compiles(text("A").frame(alignment = 3))
  doAssert not compiles(text("A").font(leading))
  doAssert not compiles(image("a.png", 1))

func textValue*(s: string): PropValue = PropValue(kind: pvText, text: s)
func intValue*(n: int): PropValue = PropValue(kind: pvInt, number: n)
func boolValue*(b: bool): PropValue = PropValue(kind: pvBool, flag: b)
func enumValue*(typ, value: string): PropValue = PropValue(kind: pvEnum, enumType: typ, value: value)

func `==`*(a, b: View): bool =
  ## Whether two views are the same, all the way down (Nim's own == can't see through View's own children).
  if a.kind != b.kind or a.props != b.props or a.modifiers != b.modifiers or a.children.len != b.children.len:
    return false
  for i in 0 ..< a.children.len:
    if a.children[i] != b.children[i]: return false
  true

func propValue*(v: View | Modifier, key: string): PropValue =
  ## A view's or a modifier's prop, or pvAbsent if it wasn't given one.
  for (k, value) in v.props:
    if k == key: return value
  PropValue(kind: pvAbsent)

func has*(v: View | Modifier, key: string): bool = v.propValue(key).kind != pvAbsent
  ## Whether the view or modifier was given the prop.

func textOf*(v: View | Modifier, key: string, default = ""): string =
  ## A string prop, or default if it wasn't given.
  let p = v.propValue(key)
  if p.kind == pvText: p.text else: default

func intOf*(v: View | Modifier, key: string, default = 0): int =
  ## An int prop (int.high for infinity), or default if it wasn't given.
  let p = v.propValue(key)
  if p.kind == pvInt: p.number else: default

func boolOf*(v: View | Modifier, key: string, default = false): bool =
  ## A bool prop, or default if it wasn't given.
  let p = v.propValue(key)
  if p.kind == pvBool: p.flag else: default

func enumOf*(v: View | Modifier, key: string, default = ""): string =
  ## An enum prop's value's name, or default if it wasn't given.
  let p = v.propValue(key)
  if p.kind == pvEnum: p.value else: default

proc getModifier*(v: View, name: string): Option[Modifier] =
  ## The view's last modifier of this name, if it has one.
  for m in v.modifiers:
    if m.name == name: result = some(m)

proc fromProp*(p: PropValue, T: typedesc[string]): string = (if p.kind == pvText: p.text else: "")
proc fromProp*(p: PropValue, T: typedesc[int]): int = (if p.kind == pvInt: p.number else: 0)
proc fromProp*(p: PropValue, T: typedesc[bool]): bool = p.kind == pvBool and p.flag
proc fromProp*[E: enum](p: PropValue, T: typedesc[E]): E =
  ## A prop as its param's type: an enum from its value's name, the first value for none.
  if p.kind == pvEnum: parseEnum[E](p.value) else: E.low
proc optionalProp*[T](p: PropValue): Option[T] =
  ## An optional prop as its param's type, none if it wasn't given.
  if p.kind == pvAbsent: none(T) else: some(fromProp(p, T))

proc toProp*(s: string): string = s
proc intProp*(value: int): string = (if value == int.high: "infinity" else: $value)
  ## An int prop as text: the number, or infinity for int.high (frame's infinity). What a shape holds.
proc checked*[T](value: T): T = value
  ## value, which must already be a T: what props use to check their type.

proc addView*(views: var seq[View], view: View) = views.add view
proc addView*(views: var seq[View], more: openArray[View]) = views.add more

# ---- declaring primitives ----

type
  ParamKind* = enum pkProp, pkView, pkViews  ## a prop, one child view, the rest of the children
  Param* = object
    name*: string
    kind*: ParamKind
    typ*: string       ## for a prop: "string", "int", "bool" or a propEnum's name
    optional*: bool    ## for a prop: given by name, or left out

const primitives = CacheTable"ui.primitives"  # name: its params, as (name, kind, typ, optional) tuples
const primitiveNames = CacheSeq"ui.primitiveNames"
const modifiers = CacheTable"ui.modifiers"    # name: its params, as for primitives
const enums = CacheTable"ui.enums"            # name: its values
const types = CacheTable"ui.types"            # a primitive's or a modifier's name: the type it gives or takes

proc viewType*(name: string): string {.compileTime.} =
  ## The type a primitive gives, or the type a modifier goes on: View, or a primitive's own type like Text.
  if types.hasKey(name): types[name].strVal else: "View"

const inheritedModifiers = CacheTable"ui.inherited"  # name: true, for modifiers that are inherited

const modifierPlaces = CacheTable"ui.places"  # name: the place it fills, for modifiers that fill one

proc isModifier*(name: string): bool {.compileTime.} = modifiers.hasKey(name)
proc isInherited*(name: string): bool {.compileTime.} = inheritedModifiers.hasKey(name)
proc placeOf*(name: string): string {.compileTime.} =
  if modifierPlaces.hasKey(name): modifierPlaces[name].strVal else: ""

proc enumLiteral*(typ: string, n: NimNode): string {.compileTime.} =
  ## The value n names, if typ is a prop enum and n is one of its values (title, or TextStyle.title); else "".
  if not enums.hasKey(typ): return ""
  let v = if n.kind == nnkDotExpr and n[0].eqIdent(typ): n[1] else: n
  if v.kind != nnkIdent: return ""
  for value in enums[typ]:
    if v.eqIdent(value.strVal): return value.strVal

proc isPrimitive*(name: string): bool {.compileTime.} = primitives.hasKey(name)

proc primitiveList*(unused: string): seq[string] {.compileTime.} =
  ## The declared primitives. (It takes an argument because, with none, Nim would work it out once, before other
  ## packages declare theirs.)
  for name in primitiveNames: result.add name.strVal

proc paramsOf*(name: string): seq[Param] {.compileTime.} =
  ## A primitive's or a modifier's params.
  for p in (if primitives.hasKey(name): primitives[name] else: modifiers[name]):
    result.add Param(name: p[0].strVal, kind: ParamKind(p[1].intVal), typ: p[2].strVal, optional: p[3].boolVal)

macro propEnums*(): untyped =
  ## Every propEnum declared so far, with its values: @[("TextStyle", @["largeTitle", ...]), ...]. For platforms
  ## that turn a prop from the data into their own value (ui_platform_apple: Font.TextStyle).
  result = nnkBracket.newTree()
  for name, values in enums:
    var list = nnkBracket.newTree()
    for v in values: list.add newLit(v.strVal)
    result.add nnkTupleConstr.newTree(newLit(name), prefix(list, "@"))
  result = prefix(result, "@")

proc bindArgs*(call: NimNode, params: seq[Param]): seq[(Param, NimNode)] {.compileTime.} =
  ## Each argument of a call to a primitive with its param. Named arguments go to their param, the rest in order to
  ## the params that aren't optional, a varargs[View] takes what is left, and anything left after that goes to the
  ## optional params, in order (a number to the next int one): .padding(horizontal, 12), .padding(12).
  let usage = "expected " & call[0].repr & "(" & params.mapIt(
    if it.optional: it.name & " = " & it.typ elif it.kind == pkViews: "children..." else: it.name).join(", ") & ")"
  var named: seq[(string, NimNode)]
  var positional: seq[NimNode]
  for arg in call[1 .. ^1]:
    if arg.kind == nnkExprEqExpr: named.add (arg[0].strVal, arg[1])
    else: positional.add arg
  var next = 0
  for p in params:
    var given = false
    for (name, value) in named:
      if name == p.name: result.add (p, value); given = true
    if given or p.optional: continue
    if p.kind == pkViews:
      while next < positional.len: result.add (p, positional[next]); inc next
    elif next < positional.len: result.add (p, positional[next]); inc next
    else: error(usage, call)
  # what is left goes to the optional params not named, in order; a number to the next int one
  for p in params:
    if next >= positional.len: break
    if not p.optional or named.anyIt(it[0] == p.name) or result.anyIt(it[0].name == p.name): continue
    if positional[next].kind in {nnkIntLit .. nnkUInt64Lit} and p.typ != "int": continue
    result.add (p, positional[next]); inc next
  if next < positional.len: error(usage, positional[next])
  var ordered: seq[(Param, NimNode)]  # in the params' order
  for p in params:
    for b in result:
      if b[0].name == p.name: ordered.add b
  result = ordered
  for (name, value) in named:
    if not params.anyIt(it.name == name): error(usage & "; no param " & name, value)

proc collect(n, into: NimNode): NimNode =
  ## Code that adds the views n gives to `into`: a view, a seq of views, or an if, case or for giving them.
  case n.kind
  of nnkStmtList, nnkStmtListExpr:
    result = newStmtList()
    for c in n: result.add collect(c, into)
  of nnkLetSection, nnkVarSection, nnkConstSection, nnkDiscardStmt, nnkCommentStmt: result = n
  of nnkIfStmt, nnkIfExpr, nnkCaseStmt, nnkWhenStmt:
    result = if n.kind == nnkIfExpr: nnkIfStmt.newTree() else: n.kind.newTree()
    for i, branch in n:
      if n.kind == nnkCaseStmt and i == 0: result.add branch; continue
      let kind = case branch.kind
        of nnkElifExpr: nnkElifBranch
        of nnkElseExpr: nnkElse
        else: branch.kind
      var b = kind.newTree(branch[0 ..< branch.len - 1])
      b.add collect(branch[^1], into)
      result.add b
  of nnkForStmt:
    result = nnkForStmt.newTree(n[0 ..< n.len - 1])
    result.add collect(n[^1], into)
  else: result = newCall(bindSym"addView", into, n)

proc checkedCall(typ: string, arg: NimNode): NimNode {.compileTime.} =
  newCall(nnkBracketExpr.newTree(bindSym"checked", ident(typ)), arg)

proc propCode*(typ: string, arg: NimNode): NimNode {.compileTime.} =
  ## The PropValue a prop of type typ holds for arg, checking arg's type: an int, a bool, the enum, or for a string
  ## anything with a `toProp` (a route, say).
  result = if typ == "string": newCall(bindSym"textValue", newCall(ident"toProp", arg))
           elif typ == "int": newCall(bindSym"intValue", checkedCall("int", arg))
           elif typ == "bool": newCall(bindSym"boolValue", checkedCall("bool", arg))
           else: newCall(bindSym"enumValue", newLit(typ), prefix(checkedCall(typ, arg), "$"))
  result.copyLineInfo(arg)

proc propText*(typ: string, arg: NimNode): NimNode {.compileTime.} =
  ## The text a prop of type typ is for arg, checking arg's type as propCode does: what a component's shape holds
  ## for a constant, which a platform writes into its code.
  result = if typ == "string": newCall(ident"toProp", arg)
           elif typ == "int": newCall(bindSym"intProp", checkedCall("int", arg))
           elif typ == "bool": prefix(checkedCall("bool", arg), "$")
           else: newCall(ident"toProp", checkedCall(typ, arg))
  result.copyLineInfo(arg)

proc buildView*(kind: string, call: NimNode): NimNode {.compileTime.} =
  ## The View a call to a primitive builds. Used by the macros `primitive` declares.
  let kids = genSym(nskVar, "kids")
  var props = nnkBracket.newTree()
  var body = newStmtList(nnkVarSection.newTree(newIdentDefs(kids, nnkBracketExpr.newTree(ident"seq", bindSym"View"))))
  for (p, arg) in bindArgs(call, paramsOf(kind)):
    case p.kind
    of pkProp: props.add nnkTupleConstr.newTree(newLit(p.name), propCode(p.typ, arg))
    of pkView: body.add newCall(bindSym"addView", kids, arg)
    of pkViews: body.add collect(arg, kids)
  let view = nnkObjConstr.newTree(bindSym"View", newColonExpr(ident"kind", newLit(kind)),
    newColonExpr(ident"props", prefix(props, "@")), newColonExpr(ident"children", kids))
  body.add(if viewType(kind) == "View": view else: newCall(ident(viewType(kind)), view))
  nnkBlockExpr.newTree(newEmptyNode(), body)

proc parseParams(head: NimNode, what: string): NimNode {.compileTime.} =
  ## A declaration's params, as the registries keep them.
  if head.kind notin {nnkCall, nnkObjConstr} or head[0].kind != nnkIdent:
    error("expected " & what & " name(param: Type, ...)", head)
  result = nnkBracket.newTree()
  var seen = pkProp
  for p in head[1 .. ^1]:
    if p.kind != nnkExprColonExpr: error("expected param: Type", p)
    var t = p[1]
    var optional = false
    if t.kind == nnkBracketExpr and t[0].eqIdent("Option"):
      optional = true
      t = t[1]
    var pk = pkProp
    var typ = ""
    if t.kind == nnkIdent and (t.eqIdent("string") or t.eqIdent("int") or t.eqIdent("bool") or enums.hasKey(t.strVal)):
      typ = t.strVal
    elif t.eqIdent("View"): pk = pkView
    elif t.kind == nnkBracketExpr and t[0].eqIdent("varargs") and t[1].eqIdent("View"): pk = pkViews
    else: error("params are string, int, bool, a propEnum, Option of those, View or varargs[View]", p[1])
    if optional and pk != pkProp: error("only props can be optional", p[1])
    if not optional:
      if pk < seen or seen == pkViews: error("props come first, then views, then one varargs[View]", p)
      seen = pk
    result.add nnkTupleConstr.newTree(newLit(p[0].strVal), newLit(ord(pk)), newLit(typ), newLit(optional))

proc capital(s: string): string = s[0].toUpperAscii & s[1 .. ^1]

proc propsRecord(name: string, params: NimNode): NimNode =
  ## The typed record of a primitive's or a modifier's props, and the proc that reads it from a view: for
  ## frame(maxWidth: Option[int], ...), `type FrameProps* = object maxWidth*: Option[int] ...` and
  ## `proc frameProps*(v: View | Modifier): FrameProps`. The view keeps its props as PropValues, the form every
  ## platform walks alike; the record is a typed view of them, for code that reads one primitive's.
  let typ = ident(capital(name) & "Props")
  let v = ident"v"
  var fields = nnkRecList.newTree()
  var body = newStmtList()
  for p in params:
    if ParamKind(p[1].intVal) != pkProp: continue
    let field = ident(p[0].strVal)
    let t = ident(p[2].strVal)
    let value = newCall(bindSym"propValue", v, newLit(p[0].strVal))
    if p[3].boolVal:
      fields.add newIdentDefs(postfix(field, "*"), nnkBracketExpr.newTree(bindSym"Option", t))
      body.add newAssignment(newDotExpr(ident"result", field),
                             newCall(nnkBracketExpr.newTree(bindSym"optionalProp", t), value))
    else:
      fields.add newIdentDefs(postfix(field, "*"), t)
      body.add newAssignment(newDotExpr(ident"result", field), newCall(bindSym"fromProp", value, t))
  if body.len == 0: body.add nnkDiscardStmt.newTree(newEmptyNode())
  result = newStmtList(
    nnkTypeSection.newTree(nnkTypeDef.newTree(postfix(typ, "*"), newEmptyNode(),
      nnkObjectTy.newTree(newEmptyNode(), newEmptyNode(), fields))),
    newProc(postfix(ident(name & "Props"), "*"),
            [typ, newIdentDefs(v, infix(bindSym"View", "|", bindSym"Modifier"))], body))

proc forwarder(name: string, params: seq[NimNode], build: NimNode): NimNode =
  ## macro name*(<params>): untyped = build(name, <the call, rebuilt>)
  let call = ident"call"
  newProc(postfix(ident(name), "*"),
    @[ident"untyped"] & params,  # untyped, so text(...) keeps its type, Text
    newStmtList(
      newVarStmt(call, newCall(bindSym"newCall", newCall(bindSym"ident", newLit(name)))),
      nnkForStmt.newTree(ident"a", newCall(bindSym"children", ident"args"), newCall(bindSym"add", call, ident"a")),
      newCall(bindSym"copyLineInfo", call, ident"args"),
      newCall(build, newLit(name), call)),
    nnkMacroDef)

macro primitive*(head: untyped, typ: untyped = nil): untyped =
  ## primitive name(prop: string, other: Option[int], child: View, children: varargs[View]): declares a kind of
  ## view and defines the macro name(...), which builds it. With `: Type` after it, the view has its own type,
  ## distinct from View but converting to it, which modifiers can be declared on.
  let params = parseParams(head, "primitive")
  let name = head[0].strVal
  primitives[name] = params
  primitiveNames.add newLit(name)
  result = newStmtList()
  if typ != nil:
    let t = if typ.kind == nnkStmtList: typ[0] else: typ
    if t.kind != nnkIdent: error("expected a type name", t)
    types[name] = newLit(t.strVal)
    var declared = false
    for key, _ in types:
      if key != name and primitives.hasKey(key) and types[key].strVal == t.strVal: declared = true
    if not declared:
      # type Text* = distinct View, which converts to View
      result.add nnkTypeSection.newTree(nnkTypeDef.newTree(postfix(ident(t.strVal), "*"), newEmptyNode(),
        nnkDistinctTy.newTree(bindSym"View")))
      result.add nnkConverterDef.newTree(postfix(ident("to" & t.strVal & "View"), "*"), newEmptyNode(), newEmptyNode(),
        nnkFormalParams.newTree(bindSym"View", newIdentDefs(ident"view", ident(t.strVal))), newEmptyNode(),
        newEmptyNode(), newStmtList(newCall(bindSym"View", ident"view")))
  result.add propsRecord(name, params)
  result.add forwarder(name, @[newIdentDefs(ident"args", nnkBracketExpr.newTree(ident"varargs", ident"untyped"))],
                       bindSym"buildView")

proc buildModified*(name: string, call: NimNode): NimNode {.compileTime.} =
  ## The View a call to a modifier gives: its first argument, with the modifier added. Used by the macros
  ## `modifier` declares.
  if call.len < 2: error("expected a view to modify", call)
  var rest = newCall(call[0])
  rest.copyLineInfo(call)
  for a in call[2 .. ^1]: rest.add a
  var props = nnkBracket.newTree()
  let kids = genSym(nskVar, "kids")
  var build = newStmtList(nnkVarSection.newTree(newIdentDefs(kids, nnkBracketExpr.newTree(ident"seq", bindSym"View"))))
  for (p, arg) in bindArgs(rest, paramsOf(name)):
    case p.kind
    of pkProp: props.add nnkTupleConstr.newTree(newLit(p.name), propCode(p.typ, arg))
    of pkView: build.add newCall(bindSym"addView", kids, arg)
    of pkViews: build.add collect(arg, kids)
  let target = viewType(name)
  # let given = <the view>; when it isn't a Text (or, for View, anything that converts to one): an error.
  # The view keeps its type, so text(...).fontDesign(serif).font(title) works.
  let targetType = if target == "View": bindSym"View" else: ident(target)
  let given = genSym(nskLet, "given")
  let v = genSym(nskVar, "view")
  let wrong = if target == "View": prefix(newCall(ident"compiles", newCall(bindSym"View", given)), "not")
              else: infix(newCall(ident"typeof", given), "isnot", targetType)
  var check = nnkWhenStmt.newTree(nnkElifBranch.newTree(wrong,
    nnkPragma.newTree(newColonExpr(ident"error", newLit(name & " goes on " & target & ", and this isn't one")))))
  check.copyLineInfo(call[1])
  check[0][1].copyLineInfo(call[1])
  check[0][1][0].copyLineInfo(call[1])
  nnkBlockExpr.newTree(newEmptyNode(), newStmtList(
    newLetStmt(given, call[1]),
    check,
    build,
    newVarStmt(v, newCall(bindSym"View", given)),
    newCall(bindSym"add", newDotExpr(v, ident"modifiers"), nnkObjConstr.newTree(bindSym"Modifier",
      newColonExpr(ident"name", newLit(name)), newColonExpr(ident"props", prefix(props, "@")),
      newColonExpr(ident"children", kids), newColonExpr(ident"inherited", newLit(isInherited(name))),
      newColonExpr(ident"place", newLit(placeOf(name))))),
    newCall(newCall(ident"typeof", given), v)))

macro modifier*(head: untyped): untyped =
  ## modifier Type.name(prop: Type, ...): declares a modifier on views of a primitive's type (or on any view, with
  ## View. or no type), and defines the macro name(view, ...), so view.name(...) gives the view with it, of the same
  ## type. Its params are props and, as a primitive's, views: a toolbar's items.
  var head = head
  var target = "View"
  if head.kind in {nnkCall, nnkObjConstr} and head[0].kind == nnkDotExpr:
    target = head[0][0].strVal
    head = nnkCall.newTree(@[head[0][1]] & head[1 .. ^1])
  let params = parseParams(head, "modifier")
  let name = head[0].strVal
  if target != "View": types[name] = newLit(target)
  modifiers[name] = params
  newStmtList(propsRecord(name, params),
    forwarder(name, @[newIdentDefs(ident"args", nnkBracketExpr.newTree(ident"varargs", ident"untyped"))],
              bindSym"buildModified"))

macro inherited*(decl: untyped): untyped =
  ## inherited modifier View.name(...): a modifier that applies to everything inside the view too.
  if decl.kind != nnkCommand or not decl[0].eqIdent("modifier"): error("expected inherited modifier View.name(...)", decl)
  let head = decl[1]
  if head.kind notin {nnkCall, nnkObjConstr}: error("expected inherited modifier View.name(...)", decl)
  if head[0].kind == nnkDotExpr and not head[0][0].eqIdent("View"):
    error("an inherited modifier goes on any View", head[0][0])
  let name = (if head[0].kind == nnkDotExpr: head[0][1] else: head[0]).strVal
  inheritedModifiers[name] = newLit(true)
  newCall(bindSym"modifier", head)

macro fills*(name: untyped, place: static string): untyped =
  ## fills navigationTitle, "title": the modifier puts what it is given in a named place, which what draws the
  ## window draws (a title bar, a toolbar), wherever in the view it is, as SwiftUI's .navigationTitle and .toolbar
  ## do. A platform finds it with placed, by the place, so it needn't know the modifier.
  if not modifiers.hasKey(name.strVal): error("fills goes after the modifier's declaration", name)
  modifierPlaces[name.strVal] = newLit(place)

proc placed*(view: View, place: string, deep = true): Option[Modifier] =
  ## What the view puts in the place: the innermost modifier filling it, as SwiftUI's, the last child's first (a
  ## split view's window has its page's title, not its sidebar's), then what its modifiers are given, then its own,
  ## the last first. With deep = false, its own alone.
  if deep:
    for i in countdown(view.children.high, 0):
      result = placed(view.children[i], place)
      if result.isSome: return
    for m in view.modifiers:
      for c in m.children:
        result = placed(c, place)
        if result.isSome: return
  for i in countdown(view.modifiers.high, 0):
    if view.modifiers[i].place == place: return some(view.modifiers[i])

proc without*(view: View, place: string): View =
  ## The view without its own modifiers that fill the place: a page without its toolbar, which its column draws.
  result = view
  result.modifiers = view.modifiers.filterIt(it.place != place)

macro propEnum*(body: untyped): untyped =
  ## propEnum:
  ##   type TextStyle* = enum largeTitle, title, ...
  ## An enum that can be a prop: it is pure, its values can be written alone (title) where that is clear, and the
  ## prop is the value's name.
  let section = if body.kind == nnkStmtList: body[0] else: body
  if section.kind != nnkTypeSection or section.len != 1 or section[0][2].kind != nnkEnumTy:
    error("expected one enum type", body)
  let def = section[0]
  var nameNode = def[0]
  if nameNode.kind == nnkPragmaExpr: nameNode = nameNode[0]
  def[0] = nnkPragmaExpr.newTree(nameNode, nnkPragma.newTree(ident"pure"))
  let name = (if nameNode.kind == nnkPostfix: nameNode[1] else: nameNode).strVal
  var values = nnkBracket.newTree()
  for v in def[2][1 .. ^1]: values.add newLit((if v.kind == nnkEnumFieldDef: v[0] else: v).strVal)
  enums[name] = values
  result = newStmtList(section,
    newProc(postfix(ident"toProp", "*"), [ident"string", newIdentDefs(ident"value", ident(name))],
            prefix(ident"value", "$")))
