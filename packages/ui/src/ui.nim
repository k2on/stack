## Views as data: a kind, string props and children. Platforms render them with rules, tried in order; the first
## that knows a view's kind renders it.
import std/[macros, options, sequtils, strutils]

type
  View* = object
    kind*: string
    props*: seq[(string, string)]
    children*: seq[View]
  Render* = proc (view: View): string
  Rule* = proc (view: View, render: Render): Option[string]

proc prop*(v: View, key: string): string =
  for (k, value) in v.props:
    if k == key: return value
  ""

proc text*(s: string): View = View(kind: "text", props: @[("value", s)])
proc vstack*(children: varargs[View]): View = View(kind: "vstack", children: @children)
proc hstack*(children: varargs[View]): View = View(kind: "hstack", children: @children)

proc render*(rules: openArray[Rule], view: View): string =
  let all = @rules
  proc renderChild(child: View): string = render(all, child)
  for rule in rules:
    let html = rule(view, renderChild)
    if html.isSome: return html.get
  raise newException(ValueError, "no renderer for " & view.kind)

# ---- components ----
#
#   component row(db: Db, i: int):
#     hstack:
#       text marker(db, i)
#       text title(db, i)
#
#   component player(db: Db):
#     vstack:
#       text status(db)
#       if playing(db):
#         text "Playing"
#       else:
#         text "Paused"
#       for i in 0 ..< trackCount(db):
#         row(db, i)
#
# A component's body has vstack: and hstack: blocks, `text expr`, if/elif/else, `for x in ...:`, and calls to other
# components. For `player` the macro defines:
#   PlayerModel        every value and condition the view shows, with child components' models nested inside
#   playerModel(db)    computes it; values inside a branch are only computed when that branch is taken
#   playerView(model)  the View for a model, so every platform renders the same data
#   player(db)         playerView(playerModel(db))
#   playerShape        the view's structure, which platforms turn into native code (ui_platform_apple: SwiftUI)
# A screen is then one call: the root model, which holds the models of everything nested in it.

type
  ShapeKind* = enum skText, skStack, skIf, skFor, skChild
  ShapeNode* = object
    case kind*: ShapeKind
    of skText:
      literal*: string   ## the text when it is fixed
      field*: string     ## else the model field holding it
    of skStack:
      axis*: string      ## "vstack" or "hstack"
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
  FieldKind* = enum fkText, fkBool, fkList, fkModel
  ModelField* = object
    name*: string
    kind*: FieldKind
    model*: string       ## the item or child model type, for fkList and fkModel
  ModelType* = object
    name*: string
    fields*: seq[ModelField]
  Shape* = object
    name*: string
    models*: seq[ModelType]  ## the component's model first, then its loop item models
    body*: ShapeNode


type ComponentBuilder = object
  component: string
  models: seq[ModelType]

proc capital(s: string): string = s[0].toUpperAscii & s[1 .. ^1]

proc addField(b: var ComponentBuilder, model: int, base: string, kind: FieldKind, typ = ""): string =
  ## Adds a field named after base, numbered if the name is taken.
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
  else: "value"

proc headOf(n: NimNode): string =
  if n.kind in {nnkCall, nnkCommand} and n[0].kind == nnkIdent: n[0].strVal else: ""

proc walk(b: var ComponentBuilder, n: NimNode, model: int, target: NimNode,
          shapes: var seq[ShapeNode]): NimNode =
  ## The statements that fill `target` (a value of models[model]) for this part of the body, adding its shape.
  result = newStmtList()
  case n.kind
  of nnkStmtList:
    for child in n: result.add b.walk(child, model, target, shapes)
  of nnkIfStmt:
    let branch = n[0]
    if branch.kind != nnkElifBranch: error("expected if", n)
    let field = b.addField(model, nameOf(branch[0]), fkBool)
    result.add newAssignment(newDotExpr(target, ident(field)), branch[0])
    var node = ShapeNode(kind: skIf, cond: field)
    let thenCode = b.walk(branch[1], model, target, node.then)
    var elseCode = newStmtList()
    if n.len > 1:
      let rest = if n[1].kind == nnkElse: n[1][0] else: nnkIfStmt.newTree(n[1 .. ^1])
      elseCode = b.walk(rest, model, target, node.otherwise)
    thenCode.add nnkDiscardStmt.newTree(newEmptyNode())
    elseCode.add nnkDiscardStmt.newTree(newEmptyNode())
    result.add nnkIfStmt.newTree(nnkElifBranch.newTree(newDotExpr(target, ident(field)), thenCode),
                                 nnkElse.newTree(elseCode))
    shapes.add node
  of nnkForStmt:
    let item = b.component.capital & "Item" & $b.models.len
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
    case head
    of "text":
      if n.len != 2: error("expected text expr", n)
      if n[1].kind in {nnkStrLit, nnkRStrLit, nnkTripleStrLit}:
        shapes.add ShapeNode(kind: skText, literal: n[1].strVal)
      else:
        let field = b.addField(model, nameOf(n[1]), fkText)
        result.add newAssignment(newDotExpr(target, ident(field)), n[1])
        shapes.add ShapeNode(kind: skText, field: field)
    of "vstack", "hstack":
      if n.len != 2 or n[1].kind != nnkStmtList: error("expected " & head & ": and an indented block", n)
      var node = ShapeNode(kind: skStack, axis: head)
      result.add b.walk(n[1], model, target, node.children)
      shapes.add node
    of "":
      error("expected vstack, hstack, text, if, for or a component", n)
    else:
      let field = b.addField(model, head, fkModel, head.capital & "Model")
      var call = newCall(ident(head & "Model"))
      for arg in n[1 .. ^1]: call.add arg
      result.add newAssignment(newDotExpr(target, ident(field)), call)
      shapes.add ShapeNode(kind: skChild, slot: field, component: head)
  else:
    error("expected vstack, hstack, text, if, for or a component", n)

proc shapeCode(n: ShapeNode): string =
  ## Nim source that builds n.
  case n.kind
  of skText: "ShapeNode(kind: skText, literal: " & newLit(n.literal).repr & ", field: " & newLit(n.field).repr & ")"
  of skStack:
    "ShapeNode(kind: skStack, axis: " & newLit(n.axis).repr & ", children: @[" &
      n.children.mapIt(shapeCode(it)).join(", ") & "])"
  of skIf:
    "ShapeNode(kind: skIf, cond: " & newLit(n.cond).repr & ", then: @[" & n.then.mapIt(shapeCode(it)).join(", ") &
      "], otherwise: @[" & n.otherwise.mapIt(shapeCode(it)).join(", ") & "])"
  of skFor:
    "ShapeNode(kind: skFor, list: " & newLit(n.list).repr & ", body: @[" & n.body.mapIt(shapeCode(it)).join(", ") & "])"
  of skChild:
    "ShapeNode(kind: skChild, slot: " & newLit(n.slot).repr & ", component: " & newLit(n.component).repr & ")"

proc viewCode(n: ShapeNode, model: string, into: string, depth: int): string =
  ## Nim statements that add n's views, read from `model`, to the seq `into`.
  let pad = repeat("  ", depth)
  case n.kind
  of skText:
    pad & into & ".add text(" & (if n.field == "": newLit(n.literal).repr else: model & "." & n.field) & ")\n"
  of skStack:
    let kids = "kids" & $depth
    var s = pad & "block:\n" & pad & "  var " & kids & ": seq[View]\n"
    for c in n.children: s.add viewCode(c, model, kids, depth + 1)
    s & pad & "  " & into & ".add " & n.axis & "(" & kids & ")\n"
  of skIf:
    var s = pad & "if " & model & "." & n.cond & ":\n" & pad & "  discard\n"
    for c in n.then: s.add viewCode(c, model, into, depth + 1)
    s.add pad & "else:\n" & pad & "  discard\n"
    for c in n.otherwise: s.add viewCode(c, model, into, depth + 1)
    s
  of skFor:
    let item = "it" & $depth
    var s = pad & "for " & item & " in " & model & "." & n.list & ":\n" & pad & "  discard\n"
    for c in n.body: s.add viewCode(c, item, into, depth + 1)
    s
  of skChild:
    pad & into & ".add " & n.component & "View(" & model & "." & n.slot & ")\n"

proc fieldType(f: ModelField): string =
  case f.kind
  of fkText: "string"
  of fkBool: "bool"
  of fkList: "seq[" & f.model & "]"
  of fkModel: f.model

macro component*(head, body: untyped): untyped =
  if head.kind notin {nnkCall, nnkObjConstr} or head[0].kind != nnkIdent:
    error("expected component name(param: Type, ...):", head)
  let name = head[0].strVal
  var b = ComponentBuilder(component: name, models: @[ModelType(name: name.capital & "Model")])
  var params = @[ident(name.capital & "Model")]
  var args: seq[NimNode]
  for p in head[1 .. ^1]:
    if p.kind != nnkExprColonExpr: error("expected param: Type", p)
    params.add newIdentDefs(p[0], p[1])
    args.add p[0]
  var shapes: seq[ShapeNode]
  let fill = b.walk(body, 0, ident"result", shapes)
  let root = if shapes.len == 1 and shapes[0].kind in {skText, skStack, skChild}: shapes[0]
             else: ShapeNode(kind: skStack, axis: "vstack", children: shapes)

  var types = "type\n"
  for m in b.models:
    types.add "  " & m.name & "* = object\n"
    if m.fields.len == 0: types.add "    discard\n"
    for f in m.fields: types.add "    " & f.name & "*: " & fieldType(f) & "\n"
  result = parseStmt(types)
  result.add newProc(postfix(ident(name & "Model"), "*"), params, fill)
  result.add parseStmt("proc " & name & "View*(model: " & name.capital & "Model): View =\n" &
    "  var top: seq[View]\n" & viewCode(root, "model", "top", 1) & "  top[0]\n")
  result.add newProc(postfix(ident(name), "*"), @[ident"View"] & params[1 .. ^1],
                     newCall(ident(name & "View"), newCall(ident(name & "Model"), args)))
  var models = "@["
  for i, m in b.models:
    if i > 0: models.add ", "
    models.add "ModelType(name: " & newLit(m.name).repr & ", fields: @["
    for j, f in m.fields:
      if j > 0: models.add ", "
      models.add "ModelField(name: " & newLit(f.name).repr & ", kind: " & $f.kind & ", model: " & newLit(f.model).repr & ")"
    models.add "])"
  models.add "]"
  result.add parseStmt("const " & name & "Shape* = Shape(name: " & newLit(name).repr & ", models: " & models &
                       ", body: " & shapeCode(root) & ")")
