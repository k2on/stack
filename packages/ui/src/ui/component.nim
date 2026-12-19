## A component is a view of its model: a proc from a value to a View, written as plain Nim, so it runs as it reads.
## Its model is a type you declare, <Name>Model, and the code that makes one from the app's data is yours too:
##
##   type
##     Row* = object
##       name*: string
##       done*: bool
##     ListModel* = object
##       title*: string
##       empty*: bool
##       rows*: seq[Row]
##
##   proc list*(m: ListModel): View {.component.} =
##     vstack(
##       text(m.title),
##       if m.empty: text("Nothing to do")
##       else:
##         for r in m.rows:
##           hstack(if r.done: text("✓"), text(r.name)))
##
##   proc listModel*(db: Db): ListModel = ...   # plain Nim, from the app's data
##
## The body shows the model and nothing else: a prop is a literal, a constant (evaluated as the component compiles),
## or a field of the model (m.title, or r.name in a loop over m.rows); a condition is a bool field; a loop goes over
## a seq field. Anything to compute goes in the model. A child component is given a field of the model, or the loop's
## item: row(r).
##
## A component whose params are values, not one model, has those as its model: `proc link(to: string, child: View)`
## has LinkModel(to: string), declared for it, and a call gives each value as it would a prop: link(r.path, ...). One
## with no params has an empty model.
##
## A param that is a View is a slot: a view the caller gives, like a layout's page or a link's label. It isn't data,
## so it stays out of the model. In SwiftUI it is the view's content, as a VStack's is: LayoutView(model: m) { page }.
##
## For each component there is also nameShape, its structure: its model's types and its body, which platforms turn
## into native code (ui_platform_apple: a SwiftUI struct each) that draws the same model, sent to it in data's binary
## format, field by field in the order the type declares them.
import std/[macros, macrocache, sequtils, strutils]
import view

const componentParams = CacheTable"ui.componentParams"
  ## Each component's params, (name, whether it's a slot), and whether its model is one param of its own type.
const componentShapes = CacheTable"ui.componentShapes"
  ## Each component's shape, by type name, for allShapes.

type
  ShapeKind* = enum skView, skIf, skFor, skChild, skSlot
  ShapeProp* = object
    name*: string
    typ*: string         ## "string", "int" or a propEnum
    literal*: string     ## the value when it is fixed
    field*: string       ## else the model field holding it
  ShapeModifier* = object
    name*: string
    props*: seq[ShapeProp]
    children*: seq[ShapeNode]  ## the views it is given
    inherited*: bool     ## whether it applies to everything inside the view too
  ShapeNode* = object
    modifiers*: seq[ShapeModifier]  ## on a primitive or a child component
    case kind*: ShapeKind
    of skView:
      view*: string      ## the primitive
      props*: seq[ShapeProp]
      children*: seq[ShapeNode]
    of skIf:
      cond*: string      ## the bool field
      then*, otherwise*: seq[ShapeNode]
    of skFor:
      list*: string      ## the field holding one item model per pass
      body*: seq[ShapeNode]
    of skChild:
      slot*: string      ## the field holding the child's model, "." for the model itself; or "", and the child's
                         ## model is made of args, its value params (link's to), none for a child with no params
      args*: seq[ShapeProp]       ## the child's model's fields, in order, when slot is ""
      component*: string
      slotNames*: seq[string]     ## the child's slots this one fills (link's child), in order
      slotViews*: seq[ShapeNode]  ## and the view it fills each with
    of skSlot:
      slotName*: string  ## a view the component is given (a layout's page), shown here
  FieldKind* = enum fkText, fkInt, fkBool, fkList, fkModel
  ModelField* = object
    name*: string
    kind*: FieldKind
    model*: string       ## the item or child model type, for fkList and fkModel; the prop's type, a propEnum
                         ## or string, for fkText
  ModelType* = object
    name*: string
    fields*: seq[ModelField]
  Shape* = object
    name*: string
    typeName*: string        ## what its types are named after: TypeNameModel, TypeNameView
    models*: seq[ModelType]  ## the component's model first, then every object type in it, its items' and children's
    slots*: seq[string]      ## the views it is given, by param name
    body*: ShapeNode

proc capital(s: string): string = s[0].toUpperAscii & s[1 .. ^1]

proc headOf(n: NimNode): string =
  if n.kind in {nnkCall, nnkCommand} and n[0].kind == nnkIdent: n[0].strVal else: ""

# ---- the model's types ----

proc fieldOf(name: string, typ: NimNode, models: var seq[ModelType]): ModelField

proc visit(sym: NimNode, models: var seq[ModelType]) =
  ## Adds the object type and the object types in it, each once.
  let name = sym.strVal
  for m in models:
    if m.name == name: return
  let impl = sym.getTypeImpl
  if impl.kind != nnkObjectTy: error("a model is an object: " & name, sym)
  models.add ModelType(name: name)
  let at = models.high
  var fields: seq[ModelField]
  for defs in impl[2]:
    for f in defs[0 ..< defs.len - 2]:
      fields.add fieldOf((if f.kind == nnkPostfix: f[1] else: f).strVal, defs[^2], models)
  models[at].fields = fields

proc fieldOf(name: string, typ: NimNode, models: var seq[ModelType]): ModelField =
  case typ.typeKind
  of ntyString: ModelField(name: name, kind: fkText, model: "string")
  of ntyEnum: ModelField(name: name, kind: fkText, model: typ.strVal)
  of ntyInt, ntyInt8, ntyInt16, ntyInt32, ntyInt64: ModelField(name: name, kind: fkInt)
  of ntyBool: ModelField(name: name, kind: fkBool)
  of ntySequence:
    let item = typ.getTypeInst[1]
    visit(item, models)
    ModelField(name: name, kind: fkList, model: item.strVal)
  of ntyObject:
    visit(typ, models)
    ModelField(name: name, kind: fkModel, model: typ.strVal)
  else: error("a model's field is a string, int, bool, prop enum, object or seq of objects: " & name, typ)

macro modelsOf*(t: typedesc): untyped =
  ## The model type and every object type in it, its fields' kinds and types, in the order they're declared.
  var models: seq[ModelType]
  visit(t.getTypeInst[1], models)
  newLit(models)

# ---- the body's shape ----

type
  Constant = tuple[typ: string, value: NimNode]
  Walker = object
    slots: seq[string]       ## its params that are views, shown where the body names them
    model: string            ## the model param, read as m.field; "" for a component whose params are its model
    params: seq[string]      ## or those params, each a field
    loops: seq[string]       ## the loop variables the walk is in, innermost last
    constants: seq[Constant] ## props that are neither literals nor fields, evaluated as the shape is

proc expected(): string =
  "expected a primitive (" & primitiveList("").join(", ") & "), if, for, a component or a slot"

proc rootOf(n: NimNode): NimNode =
  ## The identifier a field path starts from: m for m.a.b.
  result = n
  while result.kind == nnkDotExpr: result = result[0]

proc pathOf(n: NimNode): string =
  ## The field path after the root: a.b for m.a.b, "." for m itself.
  if n.kind != nnkDotExpr: return "."
  var parts: seq[string]
  var x = n
  while x.kind == nnkDotExpr:
    parts.insert x[1].strVal
    x = x[0]
  parts.join(".")

proc reads(w: Walker, n: NimNode): bool =
  ## Whether n reads the model, a param or a loop's item anywhere in it.
  if n.kind in {nnkIdent, nnkSym}:
    return (w.model != "" and n.eqIdent(w.model)) or w.params.anyIt(n.eqIdent(it)) or w.loops.anyIt(n.eqIdent(it))
  if n.kind == nnkDotExpr: return w.reads(n[0])
  for c in n:
    if w.reads(c): return true

proc field(w: Walker, n: NimNode, what: string): string =
  ## The field path n reads where the walk is: a field of the innermost loop's item, or else of the model.
  let root = rootOf(n)
  if root.kind notin {nnkIdent, nnkSym}:
    error(what & " reads a field of the model, as m.name; compute anything else in the model", n)
  if w.loops.len > 0:
    if root.eqIdent(w.loops[^1]): return pathOf(n)
    error("inside a loop, " & what & " reads the item, " & w.loops[^1] & ": put what it needs in each item", n)
  if w.model != "" and root.eqIdent(w.model): return pathOf(n)
  for p in w.params:
    if root.eqIdent(p): return (if n.kind == nnkDotExpr: p & "." & pathOf(n) else: p)
  error(what & " reads a field of the model, as m.name; compute anything else in the model", n)

proc prop(w: var Walker, p: Param, arg: NimNode): ShapeProp =
  ## A prop: a literal, a field the model holds, or a constant, which the shape holds as it compiles.
  result = ShapeProp(name: p.name, typ: p.typ)
  let fixed = if p.typ == "int": (if arg.kind in {nnkIntLit .. nnkInt64Lit}: $arg.intVal
                                  elif arg.kind == nnkIdent and arg.eqIdent("infinity"): "infinity" else: "")
              elif p.typ == "string": (if arg.kind in {nnkStrLit, nnkRStrLit, nnkTripleStrLit}: arg.strVal else: "")
              else: enumLiteral(p.typ, arg)
  if fixed != "" or (p.typ == "string" and arg.kind in {nnkStrLit, nnkRStrLit, nnkTripleStrLit}):
    result.literal = fixed
  elif w.reads(arg):
    result.field = w.field(arg, p.name)
    if result.field == ".": error("a prop is one field of the model, not the model itself", arg)
  else:
    result.literal = "\0" & $w.constants.len
    w.constants.add (p.typ, arg)

proc props(w: var Walker, call: NimNode, params: seq[Param]): seq[ShapeProp] =
  for (p, arg) in bindArgs(call, params):
    if p.kind == pkProp: result.add w.prop(p, arg)

proc walk(w: var Walker, n: NimNode, shapes: var seq[ShapeNode])

proc branches(w: var Walker, n: NimNode, i: int, shapes: var seq[ShapeNode]) =
  ## if n[i] / elif the rest / else, each condition a bool field.
  let br = n[i]
  if br.kind in {nnkElse, nnkElseExpr}:
    w.walk(br[^1], shapes)
    return
  if not w.reads(br[0]): error("a condition is a bool field of the model, as m.done", br[0])
  var node = ShapeNode(kind: skIf, cond: w.field(br[0], "a condition"))
  w.walk(br[^1], node.then)
  if i + 1 < n.len: w.branches(n, i + 1, node.otherwise)
  shapes.add node

proc walk(w: var Walker, n: NimNode, shapes: var seq[ShapeNode]) =
  ## Adds the shape of this part of the body.
  case n.kind
  of nnkStmtList, nnkStmtListExpr:
    for c in n: w.walk(c, shapes)
  of nnkCommentStmt: discard
  of nnkLetSection, nnkVarSection, nnkConstSection:
    error("a component's body shows its model: compute values in the model", n)
  of nnkIdent, nnkSym:
    if n.strVal notin w.slots: error(expected(), n)
    shapes.add ShapeNode(kind: skSlot, slotName: n.strVal)
  of nnkPar:
    if n.len != 1: error(expected(), n)
    w.walk(n[0], shapes)
  of nnkIfStmt, nnkIfExpr: w.branches(n, 0, shapes)
  of nnkCaseStmt: error("a component chooses with if and a bool field for each choice, not case", n)
  of nnkForStmt:
    if n.len != 3 or n[0].kind != nnkIdent: error("a loop is for item in m.items", n)
    if not w.reads(n[1]): error("a loop goes over a seq field of the model, as m.items", n[1])
    var node = ShapeNode(kind: skFor, list: w.field(n[1], "a loop"))
    w.loops.add n[0].strVal
    w.walk(n[2], node.body)
    discard w.loops.pop
    shapes.add node
  of nnkCall, nnkCommand:
    let head = headOf(n)
    # view.font(title) or font(view, title)
    var modified, modArgs: NimNode = nil
    var modName = ""
    if n[0].kind == nnkDotExpr and n[0][1].kind == nnkIdent and isModifier(n[0][1].strVal):
      modName = n[0][1].strVal
      modified = n[0][0]
      modArgs = newCall(n[0][1], n[1 .. ^1])
    elif head != "" and isModifier(head):
      if n.len < 2: error("expected a view to modify", n)
      modName = head
      modified = n[1]
      modArgs = newCall(n[0], n[2 .. ^1])
    if modified != nil:
      modArgs.copyLineInfo(n)
      var inner: seq[ShapeNode]
      w.walk(modified, inner)
      let goesOn = viewType(modName)
      if inner.len != 1 or inner[0].kind notin {skView, skChild, skSlot} or (goesOn != "View" and inner[0].kind != skView):
        error(modName & " goes on " & (if goesOn == "View": "a view" else: goesOn) & ", like text(...)", modified)
      if goesOn != "View" and viewType(inner[0].view) != goesOn:
        error(modName & " goes on " & goesOn & ", and " & inner[0].view & " is " & viewType(inner[0].view), modified)
      var m = ShapeModifier(name: modName, inherited: isInherited(modName))
      m.props = w.props(modArgs, paramsOf(modName))
      for (p, arg) in bindArgs(modArgs, paramsOf(modName)):
        if p.kind in {pkView, pkViews}: w.walk(arg, m.children)
      inner[0].modifiers.add m
      shapes.add inner[0]
      return
    if head != "" and isPrimitive(head):
      let params = paramsOf(head)
      var node = ShapeNode(kind: skView, view: head)
      node.props = w.props(n, params)
      for (p, arg) in bindArgs(n, params):
        if p.kind in {pkView, pkViews}: w.walk(arg, node.children)
      shapes.add node
      return
    if head == "" or not componentParams.hasKey(head): error(expected() & ", not " & n[0].repr, n)
    # a child component: its model, a field or its values, then its slots
    var params: seq[(string, string, bool)]  # (name, type, whether it's a slot)
    for p in componentParams[head][0]: params.add (p[0].strVal, p[1].strVal, p[2].boolVal)
    let ownModel = componentParams[head][1].boolVal
    var node = ShapeNode(kind: skChild, component: head)
    var position = 0
    for arg in n[1 .. ^1]:
      let (name, value) = if arg.kind == nnkExprEqExpr: (arg[0].strVal, arg[1]) else: ("", arg)
      var at = -1
      if name != "":
        for i, p in params:
          if p[0] == name: at = i
      else:
        at = position
        inc position
      if at < 0 or at >= params.len: error("no such param of " & head, arg)
      let (pName, pType, isSlot) = params[at]
      if isSlot:
        var views: seq[ShapeNode]
        w.walk(value, views)
        if views.len != 1: error("expected one view", value)
        node.slotNames.add pName
        node.slotViews.add views[0]
      elif ownModel:
        if not w.reads(value): error("a child's model is a field of this one's, as m.child", value)
        node.slot = w.field(value, "a child's model")
      else:
        node.args.add w.prop(Param(name: pName, kind: pkProp, typ: pType), value)
    shapes.add node
  else:
    error(expected(), n)

proc constantsIn(n: NimNode, constants: seq[Constant]): NimNode =
  ## The shape's literal with each constant's placeholder replaced by the code that computes it.
  if n.kind == nnkStrLit and n.strVal.startsWith("\0"):
    let (typ, value) = constants[parseInt(n.strVal[1 .. ^1])]
    return propText(typ, value)
  result = n
  for i in 0 ..< n.len: result[i] = constantsIn(n[i], constants)

proc isViewProc*(def: NimNode): bool {.compileTime.} =
  ## Whether def is a proc or func returning View, with a body.
  def.kind in {nnkProcDef, nnkFuncDef} and def.params[0].eqIdent("View") and def.body.kind != nnkEmpty

proc procName*(def: NimNode): string {.compileTime.} =
  let n = if def[0].kind == nnkPostfix: def[0][1] else: def[0]
  if n.kind == nnkAccQuoted: n[0].strVal else: n.strVal

macro registerShape*(shape: static Shape): untyped =
  ## Keeps the component's shape for allShapes.
  if not componentShapes.hasKey(shape.typeName): componentShapes[shape.typeName] = newLit(shape)
  newEmptyNode()

macro allShapes*(): untyped =
  ## The shapes of every component compiled so far, by type name: what a platform needs to draw any screen made of
  ## them (ui_platform_apple: a SwiftUI view for each). Each is kept as its literal, whose types are bound already,
  ## so any module can call allShapes without importing ui.
  result = newNimNode(nnkBracket)
  for _, shape in componentShapes: result.add shape
  result = prefix(result, "@")

macro component*(def: untyped): untyped =
  ## {.component.} on a proc returning View; see above. The proc stays as it is written; the macro checks its body
  ## shows its model and adds nameShape, and for a component whose params are its model, the model's type.
  if not isViewProc(def): error("expected a proc returning View", def)
  if def[2].kind != nnkEmpty: error("a component can't be generic", def)
  let name = procName(def)
  let exported = def[0].kind == nnkPostfix
  proc pub(s: string): NimNode =
    result = if exported: postfix(ident(s), "*") else: ident(s)
    result.copyLineInfo(def)
  let typeName = name.capital
  let modelName = typeName & "Model"
  var w = Walker()
  var values: seq[NimNode]  # the params that are values, as identDefs
  var known = nnkBracket.newTree()
  for p in def.params[1 .. ^1]:
    let isSlot = p[^2].kind == nnkIdent and p[^2].eqIdent("View")
    if not isSlot: values.add p
    for a in p[0 ..< p.len - 2]:
      let a = if a.kind == nnkPragmaExpr: a[0] else: a
      if isSlot: w.slots.add a.strVal else: w.params.add a.strVal
      known.add nnkTupleConstr.newTree(newLit(a.strVal), newLit(if isSlot: "View" else: p[^2].repr), newLit(isSlot))
  # its own model: one param of type <Name>Model; else its value params are its model
  let ownModel = w.params.len == 1 and values[0][^2].eqIdent(modelName)
  result = newStmtList()
  if ownModel:
    w.model = w.params[0]
    w.params = @[]
  else:
    for p in values:
      if p[^2].kind == nnkIdent and p[^2].strVal.endsWith("Model"):
        error("a component's model is " & modelName & ", its one param; or its params are values", p[^2])
    var fields = nnkRecList.newTree()
    for p in values:
      for a in p[0 ..< p.len - 2]:
        fields.add newIdentDefs(postfix(ident((if a.kind == nnkPragmaExpr: a[0] else: a).strVal), "*"), p[^2])
    result.add nnkTypeSection.newTree(nnkTypeDef.newTree(pub(modelName), newEmptyNode(),
      nnkObjectTy.newTree(newEmptyNode(), newEmptyNode(), fields)))
  if not componentParams.hasKey(name):
    componentParams[name] = nnkBracket.newTree(known, newLit(ownModel))
  var shapes: seq[ShapeNode]
  w.walk(def.body, shapes)
  if shapes.len == 0: error("a component must give a view", def)
  if shapes.len != 1 or shapes[0].kind notin {skView, skChild}:
    error("a component gives one view; put several in a stack", def)
  result.add def
  let body = constantsIn(newLit(shapes[0]), w.constants)
  let shape = nnkObjConstr.newTree(bindSym"Shape", newColonExpr(ident"name", newLit(name)),
    newColonExpr(ident"typeName", newLit(typeName)),
    newColonExpr(ident"models", newCall(bindSym"modelsOf", ident(modelName))),
    newColonExpr(ident"slots", newLit(w.slots)), newColonExpr(ident"body", body))
  result.add newConstStmt(pub(name & "Shape"), shape)
  result.add newCall(bindSym"registerShape", ident(name & "Shape"))
