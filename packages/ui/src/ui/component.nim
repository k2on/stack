## A component is a proc that returns a View, written as plain Nim:
##
##   proc item(db: Db, i: int): View {.component.} =
##     hstack:
##       if done(db, i):
##         text "✓"
##       text name(db, i)
##
##   proc list(db: Db): View {.component.} =
##     vstack(
##       text(title(db)),
##       if empty(db): text("Nothing to do")
##       else:
##         for i in 0 ..< count(db): item(db, i))
##
## Its body is primitives (text, vstack, link, ...) and calls to other components, with if/elif/else, case, for and
## let among them, written as calls (vstack(a, b)) or as blocks (vstack: and a line per child). Without the pragma the
## proc builds its View directly; with it (and in a router page, where every proc returning View is a component), the
## proc keeps its signature and for `list` there is also:
##   ListModel          every prop the view shows that isn't fixed, every condition, and child components' models
##   listModel(db)      computes it; values inside a branch are only computed when that branch is taken
##   listView(model)    the View for a model, so every platform renders the same data
##   listShape          the view's structure, which platforms turn into native code (ui_platform_apple: SwiftUI)
## and list(db) is listView(listModel(db)). A screen is then one call: the root model, which holds the models of
## everything nested in it.
##
## A param that is a View is a slot: a view the caller gives, like a layout's page or a link's label. It isn't data,
## so it stays out of the model: layoutModel(db) and layoutView(model, page). In SwiftUI it is the view's content,
## as a VStack's is: LayoutView(model: m) { page }.
import std/[macros, macrocache, sequtils, strutils]
import view

const componentParams = CacheTable"ui.componentParams"
  ## Each component's params, (name, whether it's a slot), so a call to one knows which arguments are views.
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
      slot*: string      ## the field holding the child's model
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
    models*: seq[ModelType]  ## the component's model first, then its loop item models
    slots*: seq[string]      ## the views it is given, by param name
    body*: ShapeNode

type
  ComponentBuilder = object
    component: string
    typeName: string     ## what its types are named after: Model, Item1, ... follow it
    slots: seq[string]   ## its params that are views, shown where the body names them
    models: seq[ModelType]
    views: seq[string]   ## the procs a call may name as a child component
    anyChild: bool       ## or any call at all
    checks: seq[NimNode] ## that calls to components from other modules are to components
  Branch = tuple[cond: NimNode, name: string, body: NimNode]

proc capital(s: string): string = s[0].toUpperAscii & s[1 .. ^1]

proc addField(b: var ComponentBuilder, model: int, base: string, kind: FieldKind, typ = ""): string =
  ## Adds a field named after base, numbered if the name is taken.
  let base = if base[0] in IdentStartChars: base else: "value" & base
  var name = base
  var n = 1
  while true:
    var taken = false
    for f in b.models[model].fields:
      if f.name == name: taken = true
    if not taken: break
    inc n
    name = base & $n
  b.models[model].fields.add ModelField(name: name, kind: kind, model: typ)
  name

proc nameOf(e: NimNode): string =
  ## A field name for an expression: the name of what it calls or reads.
  case e.kind
  of nnkIdent, nnkSym: e.strVal
  of nnkCall, nnkCommand: nameOf(e[0])
  of nnkDotExpr: nameOf(e[1])
  of nnkPrefix:
    if e[0].eqIdent("not"): "not" & capital(nameOf(e[1])) else: nameOf(e[1])
  of nnkPar, nnkStmtListExpr: nameOf(e[^1])
  of nnkAccQuoted: nameOf(e[0])
  of nnkIntLit .. nnkUInt64Lit: $e.intVal
  of nnkStrLit, nnkRStrLit:
    # its letters and digits: "text-0" is text0
    var name = ""
    for c in e.strVal:
      if c in IdentChars and c != '_': name.add c
    if name.len > 0 and name[0] in IdentStartChars: name else: "value"
  of nnkInfix:
    if e[0].eqIdent("&"):  # "#" & $i is named after i
      for x in e[1 .. 2]:
        if x.kind notin nnkLiterals: return nameOf(x)
      return "value"
    let op = case e[0].strVal
      of ">": "above"
      of "<": "below"
      of ">=": "atLeast"
      of "<=": "atMost"
      of "==": "is"
      of "!=": "isNot"
      of "in": "in"
      of "and": "and"
      of "or": "or"
      else: ""
    if op == "": "value" else: nameOf(e[1]) & capital(op) & capital(nameOf(e[2]))
  else: "value"

proc headOf(n: NimNode): string =
  if n.kind in {nnkCall, nnkCommand} and n[0].kind == nnkIdent: n[0].strVal else: ""

proc set(target: NimNode, field: string, value: NimNode): NimNode =
  result = newAssignment(newDotExpr(target, ident(field)), value)
  result.copyLineInfo(value)

proc walk(b: var ComponentBuilder, n: NimNode, model: int, target: NimNode,
          shapes: var seq[ShapeNode]): NimNode

proc branches(b: var ComponentBuilder, conds: seq[Branch], i: int, otherwise: NimNode, model: int,
              target: NimNode, shapes: var seq[ShapeNode]): NimNode =
  ## if conds[i] / elif the rest / else otherwise, each condition kept in a bool field.
  let field = b.addField(model, conds[i].name, fkBool)
  result = newStmtList(set(target, field, conds[i].cond))
  var node = ShapeNode(kind: skIf, cond: field)
  let thenCode = b.walk(conds[i].body, model, target, node.then)
  var elseCode = newStmtList()
  if i + 1 < conds.len: elseCode = b.branches(conds, i + 1, otherwise, model, target, node.otherwise)
  elif otherwise != nil: elseCode = b.walk(otherwise, model, target, node.otherwise)
  thenCode.add nnkDiscardStmt.newTree(newEmptyNode())
  elseCode.add nnkDiscardStmt.newTree(newEmptyNode())
  result.add nnkIfStmt.newTree(nnkElifBranch.newTree(newDotExpr(target, ident(field)), thenCode),
                               nnkElse.newTree(elseCode))
  shapes.add node

proc expected(child: string): string =
  ## The error for a call that isn't a view.
  "expected a primitive (" & primitiveList(child).join(", ") & "), if, case, for or " & child

proc props(b: var ComponentBuilder, call: NimNode, params: seq[Param], model: int, target: NimNode,
           props: var seq[ShapeProp], modifier: string): NimNode =
  ## The props a call gives: fixed ones go in the shape, the rest in model fields that `target` fills.
  result = newStmtList()
  let first = if params.len > 0: params[0].name else: ""
  for (p, arg) in bindArgs(call, params):
    if p.kind != pkProp: continue
    let fixed = if p.typ == "int": (if arg.kind in {nnkIntLit .. nnkInt64Lit}: $arg.intVal
                                    elif arg.kind == nnkIdent and arg.eqIdent("infinity"): "infinity" else: "")
                elif p.typ == "string": (if arg.kind in {nnkStrLit, nnkRStrLit, nnkTripleStrLit}: arg.strVal else: "")
                else: enumLiteral(p.typ, arg)
    let isFixed = fixed != "" or (p.typ == "string" and arg.kind in {nnkStrLit, nnkRStrLit, nnkTripleStrLit})
    if isFixed:
      props.add ShapeProp(name: p.name, typ: p.typ, literal: fixed)
    else:
      # named after what it shows (title); a modifier's or a later prop also after its name (titleFont, titleSize)
      let suffix = if modifier != "": modifier elif p.name != first: p.name else: ""
      let named = nameOf(arg)
      let base = if suffix == "" or named.toLowerAscii.contains(p.name.toLowerAscii): named
                 elif named == "value": suffix
                 else: named & capital(suffix)
      let field = b.addField(model, base, if p.typ == "int": fkInt else: fkText, p.typ)
      result.add set(target, field, if p.typ == "int": newCall(nnkBracketExpr.newTree(bindSym"checked", ident"int"), arg)
                                    else: propCode(p.typ, arg))
      props.add ShapeProp(name: p.name, typ: p.typ, field: field)

proc walk(b: var ComponentBuilder, n: NimNode, model: int, target: NimNode,
          shapes: var seq[ShapeNode]): NimNode =
  ## The statements that fill `target` (a value of models[model]) for this part of the body, adding its shape.
  result = newStmtList()
  let child = if b.anyChild: "a component" else: "a view proc from this file or a component it imports"
  case n.kind
  of nnkStmtList, nnkStmtListExpr:
    for c in n: result.add b.walk(c, model, target, shapes)
  of nnkLetSection, nnkVarSection, nnkConstSection: result.add n
  of nnkCommentStmt: discard
  of nnkIdent, nnkSym:
    if n.strVal notin b.slots: error(expected(child), n)
    shapes.add ShapeNode(kind: skSlot, slotName: n.strVal)
  of nnkPar:
    if n.len != 1: error(expected(child), n)
    result.add b.walk(n[0], model, target, shapes)
  of nnkIfStmt, nnkIfExpr:
    var conds: seq[Branch]
    var otherwise: NimNode = nil
    for br in n:
      if br.kind in {nnkElifBranch, nnkElifExpr}: conds.add (br[0], nameOf(br[0]), br[^1])
      else: otherwise = br[^1]
    result.add b.branches(conds, 0, otherwise, model, target, shapes)
  of nnkCaseStmt:
    # case x of a, b: ... becomes if x == a or x == b: ..., with x computed once
    let selected = genSym(nskLet, "selected")
    result.add newLetStmt(selected, n[0])
    var conds: seq[Branch]
    var otherwise: NimNode = nil
    for br in n[1 .. ^1]:
      case br.kind
      of nnkOfBranch:
        var cond: NimNode = nil
        for v in br[0 ..< br.len - 1]:
          let test = if v.kind == nnkRange or (v.kind == nnkInfix and v[0].strVal in ["..", "..<"]):
                       infix(selected, "in", v)
                     else: infix(selected, "==", v)
          cond = if cond == nil: test else: infix(cond, "or", test)
        conds.add (cond, "is" & capital(nameOf(br[0])), br[^1])
      of nnkElifBranch, nnkElifExpr: conds.add (br[0], nameOf(br[0]), br[^1])
      else: otherwise = br[^1]
    result.add b.branches(conds, 0, otherwise, model, target, shapes)
  of nnkForStmt:
    let item = b.typeName.capital & "Item" & $b.models.len
    b.models.add ModelType(name: item)
    let index = b.models.high
    let field = b.addField(model, "items", fkList, item)
    let itemVar = genSym(nskVar, "item")
    var node = ShapeNode(kind: skFor, list: field)
    let bodyCode = b.walk(n[^1], index, itemVar, node.body)
    var loop = nnkForStmt.newTree()
    for i in 0 ..< n.len - 1: loop.add n[i]
    loop.add newStmtList(newVarStmt(itemVar, newCall(ident"default", ident(item))), bodyCode,
                         newCall(ident"add", newDotExpr(target, ident(field)), itemVar))
    result.add loop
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
      result.add b.walk(modified, model, target, inner)
      let goesOn = viewType(modName)
      if inner.len != 1 or inner[0].kind notin {skView, skChild, skSlot} or (goesOn != "View" and inner[0].kind != skView):
        error(modName & " goes on " & (if goesOn == "View": "a view" else: goesOn) & ", like text(...)", modified)
      if goesOn != "View" and viewType(inner[0].view) != goesOn:
        error(modName & " goes on " & goesOn & ", and " & inner[0].view & " is " & viewType(inner[0].view), modified)
      var m = ShapeModifier(name: modName, inherited: isInherited(modName))
      result.add b.props(modArgs, paramsOf(modName), model, target, m.props, modName)
      for (p, arg) in bindArgs(modArgs, paramsOf(modName)):
        if p.kind in {pkView, pkViews}: result.add b.walk(arg, model, target, m.children)
      inner[0].modifiers.add m
      shapes.add inner[0]
      return
    if head != "" and isPrimitive(head):
      let params = paramsOf(head)
      var node = ShapeNode(kind: skView, view: head)
      result.add b.props(n, params, model, target, node.props, "")
      for (p, arg) in bindArgs(n, params):
        if p.kind in {pkView, pkViews}: result.add b.walk(arg, model, target, node.children)
      shapes.add node
      return
    case head
    of "":
      error(expected(child), n)
    else:
      if not b.anyChild and head notin b.views:
        # a component from another module: an error, at the call, if it isn't one
        var check = nnkWhenStmt.newTree(nnkElifBranch.newTree(
          prefix(newCall(ident"declared", ident(head & "Model")), "not"),
          nnkPragma.newTree(newColonExpr(ident"error", newLit(expected(child) & ", not " & head)))))
        check.copyLineInfo(n)
        check[0][1].copyLineInfo(n)
        check[0][1][0].copyLineInfo(n)
        b.checks.add check
      # the child's params, if it's a component declared already: its slots take views, the rest go to its model
      var params: seq[(string, bool)]
      if componentParams.hasKey(head):
        for p in componentParams[head]: params.add (p[0].strVal, p[1].boolVal)
      var node = ShapeNode(kind: skChild, component: head)
      var call = newCall(ident(head & "Model"))
      var position = 0
      for arg in n[1 .. ^1]:
        let (name, value) = if arg.kind == nnkExprEqExpr: (arg[0].strVal, arg[1]) else: ("", arg)
        var isSlot = false
        if name != "":
          for (p, s) in params:
            if p == name: isSlot = s
        elif position < params.len:
          isSlot = params[position][1]
          inc position
        if isSlot:
          var views: seq[ShapeNode]
          result.add b.walk(value, model, target, views)
          if views.len != 1: error("expected one view", value)
          node.slotNames.add(if name != "": name else: params[position - 1][0])
          node.slotViews.add views[0]
        else: call.add arg
      let field = b.addField(model, head, fkModel, head.capital & "Model")
      result.add set(target, field, call)
      node.slot = field
      shapes.add node
  else:
    error(expected(child), n)

proc seqOfViews(name: NimNode): NimNode =
  ## var name: seq[View]
  nnkVarSection.newTree(newIdentDefs(name, nnkBracketExpr.newTree(ident"seq", ident"View")))

proc propsCode(ps: seq[ShapeProp], model: NimNode): NimNode =
  ## The props of a view or a modifier, read from the model where they aren't fixed: @[("value", model.title)].
  result = nnkBracket.newTree()
  for p in ps:
    let value = if p.field == "": newLit(p.literal)
                elif p.typ == "int": newCall(ident"intProp", newDotExpr(model, ident(p.field)))
                else: newDotExpr(model, ident(p.field))
    result.add nnkTupleConstr.newTree(newLit(p.name), value)
  result = prefix(result, "@")

proc viewCode(n: ShapeNode, model, into: NimNode, depth: int): NimNode =
  ## Statements that add n's views, read from `model`, to the seq `into`.
  result = newStmtList()
  # a modifier's views (a toolbar's items) are built first, each modifier's into a seq of its own
  var modKids = newStmtList()
  var mods = nnkBracket.newTree()
  for i, m in n.modifiers:
    let kids = ident("modKids" & $depth & "x" & $i)
    var made = nnkObjConstr.newTree(ident"Modifier", newColonExpr(ident"name", newLit(m.name)),
                                    newColonExpr(ident"props", propsCode(m.props, model)))
    if m.children.len > 0:
      modKids.add seqOfViews(kids)
      for c in m.children: modKids.add viewCode(c, model, kids, depth + 1)
      made.add newColonExpr(ident"children", kids)
    made.add newColonExpr(ident"inherited", newLit(m.inherited))
    mods.add made
  case n.kind
  of skView:
    # block: var kids; <children>; into.add View(...)
    let kids = ident("kids" & $depth)
    var body = newStmtList(seqOfViews(kids), modKids)
    for c in n.children: body.add viewCode(c, model, kids, depth + 1)
    body.add newCall(ident"add", into, nnkObjConstr.newTree(ident"View",
      newColonExpr(ident"kind", newLit(n.view)), newColonExpr(ident"props", propsCode(n.props, model)),
      newColonExpr(ident"children", kids), newColonExpr(ident"modifiers", prefix(mods, "@"))))
    result.add nnkBlockStmt.newTree(newEmptyNode(), body)
  of skIf:
    var then = newStmtList(nnkDiscardStmt.newTree(newEmptyNode()))
    for c in n.then: then.add viewCode(c, model, into, depth + 1)
    var otherwise = newStmtList(nnkDiscardStmt.newTree(newEmptyNode()))
    for c in n.otherwise: otherwise.add viewCode(c, model, into, depth + 1)
    result.add nnkIfStmt.newTree(nnkElifBranch.newTree(newDotExpr(model, ident(n.cond)), then),
                                 nnkElse.newTree(otherwise))
  of skFor:
    let item = ident("it" & $depth)
    var body = newStmtList(nnkDiscardStmt.newTree(newEmptyNode()))
    for c in n.body: body.add viewCode(c, item, into, depth + 1)
    result.add nnkForStmt.newTree(item, newDotExpr(model, ident(n.list)), body)
  of skChild, skSlot:
    # block: var slots0: seq[View]; <each slot's view>; var child = linkView(model.link, slots0[0]); <modifiers>
    let slots = ident("slots" & $depth)
    var body = newStmtList(seqOfViews(slots), modKids)
    var made: NimNode
    if n.kind == skSlot: made = ident(n.slotName)
    else:
      for v in n.slotViews: body.add viewCode(v, model, slots, depth + 1)
      made = newCall(ident(n.component & "View"), newDotExpr(model, ident(n.slot)))
      for i in 0 ..< n.slotViews.len: made.add nnkBracketExpr.newTree(slots, newLit(i))
    let child = ident"child"
    body.add newVarStmt(child, made)
    if mods.len > 0: body.add newCall(ident"add", newDotExpr(child, ident"modifiers"), prefix(mods, "@"))
    body.add newCall(ident"add", into, child)
    result.add nnkBlockStmt.newTree(newEmptyNode(), body)

proc fieldType(f: ModelField): NimNode =
  case f.kind
  of fkText: ident"string"
  of fkInt: ident"int"
  of fkBool: ident"bool"
  of fkList: nnkBracketExpr.newTree(ident"seq", ident(f.model))
  of fkModel: ident(f.model)

proc isViewProc*(def: NimNode): bool {.compileTime.} =
  ## Whether def is a proc or func returning View, with a body.
  def.kind in {nnkProcDef, nnkFuncDef} and def.params[0].eqIdent("View") and def.body.kind != nnkEmpty

proc procName*(def: NimNode): string {.compileTime.} =
  let n = if def[0].kind == nnkPostfix: def[0][1] else: def[0]
  if n.kind == nnkAccQuoted: n[0].strVal else: n.strVal

proc viewComponent*(def: NimNode, views: seq[string] = @[], anyChild = false, typeName = ""): NimNode {.compileTime.} =
  ## The component for `proc name(params): View = body`: the model type, nameModel, nameView, nameShape and the proc
  ## itself, exported if it is. A call in the body is a child component if it names one of `views`, or any call
  ## with anyChild. Its types are named after typeName (TypeNameModel), or after its name. A param that is a View
  ## is a slot: not part of the model, nameView takes it after the model and shows it where the body names it.
  if not isViewProc(def): error("expected a proc returning View", def)
  if def[2].kind != nnkEmpty: error("a component can't be generic", def)
  let name = procName(def)
  let exported = def[0].kind == nnkPostfix
  proc pub(s: string): NimNode =
    result = if exported: postfix(ident(s), "*") else: ident(s)
    result.copyLineInfo(def)
  let typeName = (if typeName == "": name else: typeName).capital
  let modelName = typeName & "Model"
  var b = ComponentBuilder(component: name, typeName: typeName, models: @[ModelType(name: modelName)], views: views,
                           anyChild: anyChild)
  var params, slotParams: seq[NimNode]  # the model's params, and the slots
  var args, slotArgs: seq[NimNode]
  var known = newNimNode(nnkBracket)
  for p in def.params[1 .. ^1]:
    let isSlot = p[^2].kind == nnkIdent and p[^2].eqIdent("View")
    if isSlot: slotParams.add p else: params.add p
    for a in p[0 ..< p.len - 2]:
      let a = if a.kind == nnkPragmaExpr: a[0] else: a
      if isSlot:
        slotArgs.add a
        b.slots.add a.strVal
      else: args.add a
      known.add nnkTupleConstr.newTree(newLit(a.strVal), newLit(isSlot))
  if not componentParams.hasKey(name): componentParams[name] = known  # (every router page is a `page`)
  var shapes: seq[ShapeNode]
  let fill = b.walk(def.body, 0, ident"result", shapes)
  if shapes.len == 0: error("a view proc must give a view", def)
  if shapes.len != 1 or shapes[0].kind notin {skView, skChild}:
    error("a view proc gives one view; put several in a stack", def)
  let root = shapes[0]

  var types = nnkTypeSection.newTree()
  for m in b.models:
    var fields = nnkRecList.newTree()
    for f in m.fields: fields.add newIdentDefs(postfix(ident(f.name), "*"), fieldType(f))
    types.add nnkTypeDef.newTree(pub(m.name), newEmptyNode(), nnkObjectTy.newTree(newEmptyNode(), newEmptyNode(), fields))
  result = newStmtList(b.checks)  # before the model types, which name the child models
  result.add types
  result.add newProc(pub(name & "Model"), @[ident(modelName)] & params, fill)
  var viewParams = @[ident"View", newIdentDefs(ident"model", ident(modelName))]
  for s in b.slots: viewParams.add newIdentDefs(ident(s), ident"View")
  let top = ident"top"
  result.add newProc(pub(name & "View"), viewParams, newStmtList(seqOfViews(top),
    viewCode(root, ident"model", top, 1), nnkBracketExpr.newTree(top, newLit(0))))
  result.add newProc(pub(name), @[ident"View"] & def.params[1 .. ^1].toSeq,
                     newCall(ident(name & "View"), @[newCall(ident(name & "Model"), args)] & slotArgs))
  let shape = newLit(Shape(name: name, typeName: typeName, models: b.models, slots: b.slots, body: root))
  if not componentShapes.hasKey(typeName): componentShapes[typeName] = shape
  result.add newConstStmt(pub(name & "Shape"), shape)

macro allShapes*(): untyped =
  ## The shapes of every component compiled so far, by type name: what a platform needs to draw any screen made of
  ## them (ui_platform_apple: a SwiftUI view for each). Each is kept as its literal, whose types are bound already,
  ## so any module can call allShapes without importing ui.
  result = newNimNode(nnkBracket)
  for _, shape in componentShapes: result.add shape
  result = prefix(result, "@")

template plain*() {.pragma.}
  ## {.plain.} on a proc returning View: it builds its View directly, as plain Nim, rather than as a component, so
  ## it can show views made elsewhere. Router pages use it to opt out of being components.

macro component*(def: untyped): untyped =
  ## {.component.} on a proc returning View; see above.
  viewComponent(def, anyChild = true)
