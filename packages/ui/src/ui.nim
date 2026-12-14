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
proc linkTo*(to: string): string = to
proc linkTo*[R](to: R): string =
  ## Where a link goes: a path, or anything with a `path` proc, like the Route enum router's routeEnum makes.
  mixin path
  path(to)
proc link*[R](to: R, child: View): View = View(kind: "link", props: @[("to", linkTo(to))], children: @[child])

proc addView*(views: var seq[View], view: View) = views.add view
proc addView*(views: var seq[View], more: openArray[View]) = views.add more

proc collect(n, into: NimNode): NimNode =
  ## Code that adds the views n gives to `into`, for stacks written with if, case and for inside them.
  case n.kind
  of nnkStmtList, nnkStmtListExpr:
    result = newStmtList()
    for c in n: result.add collect(c, into)
  of nnkLetSection, nnkVarSection, nnkConstSection, nnkDiscardStmt: result = n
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

proc stack(kind: string, args: NimNode): NimNode =
  let kids = genSym(nskVar, "kids")
  result = newStmtList(nnkVarSection.newTree(newIdentDefs(kids, nnkBracketExpr.newTree(ident"seq", bindSym"View"))))
  for a in args: result.add collect(a, kids)
  result.add nnkObjConstr.newTree(bindSym"View", newColonExpr(ident"kind", newLit(kind)),
                                  newColonExpr(ident"children", kids))
  result = nnkBlockExpr.newTree(newEmptyNode(), result)

macro vstack*(children: varargs[untyped]): View =
  ## A column of views. Each child is a view, a seq of views, or an if, case or for giving views:
  ##   vstack(text("A"), if done: text("✓") else: text("…"), for i in 0 ..< 3: text($i))
  stack("vstack", children)

macro hstack*(children: varargs[untyped]): View =
  ## A row of views; children as in vstack.
  stack("hstack", children)

proc render*(rules: openArray[Rule], view: View): string =
  let all = @rules
  proc renderChild(child: View): string = render(all, child)
  for rule in rules:
    let html = rule(view, renderChild)
    if html.isSome: return html.get
  raise newException(ValueError, "no renderer for " & view.kind)

# ---- components ----
#
# A component is a proc that returns a View, written as plain Nim:
#
#   proc item(db: Db, i: int): View {.component.} =
#     hstack:
#       if done(db, i):
#         text "✓"
#       text name(db, i)
#
#   proc list(db: Db): View {.component.} =
#     vstack(
#       text(title(db)),
#       if empty(db): text("Nothing to do")
#       else:
#         for i in 0 ..< count(db): item(db, i))
#
# Its body is text, vstack, hstack and link, with if/elif/else, case, for and let among them and calls to other
# components, written as calls (vstack(a, b)) or as blocks (vstack: and a line per child). Without the pragma the
# proc builds its View directly; with it (and in a router page, where every proc returning View is a component), the
# proc keeps its signature and for `list` there is also:
#   ListModel          every value and condition the view shows, with child components' models nested inside
#   listModel(db)      computes it; values inside a branch are only computed when that branch is taken
#   listView(model)    the View for a model, so every platform renders the same data
#   listShape          the view's structure, which platforms turn into native code (ui_platform_apple: SwiftUI)
# and list(db) is listView(listModel(db)). A screen is then one call: the root model, which holds the models of
# everything nested in it.

type
  ShapeKind* = enum skText, skStack, skLink, skIf, skFor, skChild
  ShapeNode* = object
    case kind*: ShapeKind
    of skText:
      literal*: string   ## the text when it is fixed
      field*: string     ## else the model field holding it
    of skStack:
      axis*: string      ## "vstack" or "hstack"
      children*: seq[ShapeNode]
    of skLink:
      to*: string        ## the field holding the path
      content*: seq[ShapeNode]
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

type
  ComponentBuilder = object
    component: string
    models: seq[ModelType]
    views: seq[string]   ## the procs a call may name as a child component
    anyChild: bool       ## or any call at all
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
    if e.strVal.len > 0 and e.strVal.allCharsInSet(IdentChars): e.strVal else: "value"
  of nnkInfix:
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

const expected = "expected text, vstack, hstack, link, if, case, for or "

proc walk(b: var ComponentBuilder, n: NimNode, model: int, target: NimNode,
          shapes: var seq[ShapeNode]): NimNode =
  ## The statements that fill `target` (a value of models[model]) for this part of the body, adding its shape.
  result = newStmtList()
  let child = if b.anyChild: "a component" else: "a view proc from this file"
  case n.kind
  of nnkStmtList, nnkStmtListExpr:
    for c in n: result.add b.walk(c, model, target, shapes)
  of nnkLetSection, nnkVarSection, nnkConstSection: result.add n
  of nnkCommentStmt: discard
  of nnkPar:
    if n.len != 1: error(expected & child, n)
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
      if n.len != 2: error("expected text(expr)", n)
      if n[1].kind in {nnkStrLit, nnkRStrLit, nnkTripleStrLit}:
        shapes.add ShapeNode(kind: skText, literal: n[1].strVal)
      else:
        let field = b.addField(model, nameOf(n[1]), fkText)
        result.add set(target, field, n[1])
        shapes.add ShapeNode(kind: skText, field: field)
    of "vstack", "hstack":
      var node = ShapeNode(kind: skStack, axis: head)
      for arg in n[1 .. ^1]: result.add b.walk(arg, model, target, node.children)
      shapes.add node
    of "link":
      if n.len != 3: error("expected link(to, view)", n)
      let field = b.addField(model, nameOf(n[1]) & "Link", fkText)
      result.add set(target, field, newCall(bindSym"linkTo", n[1]))
      var node = ShapeNode(kind: skLink, to: field)
      result.add b.walk(n[2], model, target, node.content)
      shapes.add node
    of "":
      error(expected & child, n)
    else:
      if not b.anyChild and head notin b.views: error(expected & child & ", not " & head, n)
      let field = b.addField(model, head, fkModel, head.capital & "Model")
      var call = newCall(ident(head & "Model"))
      for arg in n[1 .. ^1]: call.add arg
      result.add set(target, field, call)
      shapes.add ShapeNode(kind: skChild, slot: field, component: head)
  else:
    error(expected & child, n)

proc shapeCode(n: ShapeNode): string =
  ## Nim source that builds n.
  proc list(nodes: seq[ShapeNode]): string = "@[" & nodes.mapIt(shapeCode(it)).join(", ") & "]"
  case n.kind
  of skText: "ShapeNode(kind: skText, literal: " & newLit(n.literal).repr & ", field: " & newLit(n.field).repr & ")"
  of skStack: "ShapeNode(kind: skStack, axis: " & newLit(n.axis).repr & ", children: " & list(n.children) & ")"
  of skLink: "ShapeNode(kind: skLink, to: " & newLit(n.to).repr & ", content: " & list(n.content) & ")"
  of skIf:
    "ShapeNode(kind: skIf, cond: " & newLit(n.cond).repr & ", then: " & list(n.then) &
      ", otherwise: " & list(n.otherwise) & ")"
  of skFor: "ShapeNode(kind: skFor, list: " & newLit(n.list).repr & ", body: " & list(n.body) & ")"
  of skChild:
    "ShapeNode(kind: skChild, slot: " & newLit(n.slot).repr & ", component: " & newLit(n.component).repr & ")"

proc viewCode(n: ShapeNode, model: string, into: string, depth: int): string =
  ## Nim statements that add n's views, read from `model`, to the seq `into`.
  let pad = repeat("  ", depth)
  proc wrap(nodes: seq[ShapeNode], make: string): string =
    # block: var kids; <nodes>; into.add <make using kids>
    let kids = "kids" & $depth
    result = pad & "block:\n" & pad & "  var " & kids & ": seq[View]\n"
    for c in nodes: result.add viewCode(c, model, kids, depth + 1)
    result.add pad & "  " & into & ".add " & make.replace("$kids", kids) & "\n"
  case n.kind
  of skText:
    pad & into & ".add text(" & (if n.field == "": newLit(n.literal).repr else: model & "." & n.field) & ")\n"
  of skStack: wrap(n.children, "View(kind: " & newLit(n.axis).repr & ", children: $kids)")
  of skLink: wrap(n.content, "View(kind: \"link\", props: @[(\"to\", " & model & "." & n.to & ")], children: $kids)")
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

proc isViewProc*(def: NimNode): bool {.compileTime.} =
  ## Whether def is a proc or func returning View, with a body.
  def.kind in {nnkProcDef, nnkFuncDef} and def.params[0].eqIdent("View") and def.body.kind != nnkEmpty

proc procName*(def: NimNode): string {.compileTime.} =
  let n = if def[0].kind == nnkPostfix: def[0][1] else: def[0]
  if n.kind == nnkAccQuoted: n[0].strVal else: n.strVal

proc viewComponent*(def: NimNode, views: seq[string] = @[], anyChild = false): NimNode {.compileTime.} =
  ## The component for `proc name(params): View = body`: the model type, nameModel, nameView, nameShape and the proc
  ## itself, exported if it is. A call in the body is a child component if it names one of `views`, or any call
  ## with anyChild.
  if not isViewProc(def): error("expected a proc returning View", def)
  if def[2].kind != nnkEmpty: error("a component can't be generic", def)
  let name = procName(def)
  let exported = def[0].kind == nnkPostfix
  let star = if exported: "*" else: ""
  proc pub(s: string): NimNode =
    result = if exported: postfix(ident(s), "*") else: ident(s)
    result.copyLineInfo(def)
  let modelName = name.capital & "Model"
  var b = ComponentBuilder(component: name, models: @[ModelType(name: modelName)], views: views, anyChild: anyChild)
  var params: seq[NimNode]
  var args: seq[NimNode]
  for p in def.params[1 .. ^1]:
    params.add p
    for a in p[0 ..< p.len - 2]: args.add(if a.kind == nnkPragmaExpr: a[0] else: a)
  var shapes: seq[ShapeNode]
  let fill = b.walk(def.body, 0, ident"result", shapes)
  if shapes.len == 0: error("a view proc must give a view", def)
  let root = if shapes.len == 1 and shapes[0].kind in {skText, skStack, skLink, skChild}: shapes[0]
             else: ShapeNode(kind: skStack, axis: "vstack", children: shapes)

  var types = "type\n"
  for m in b.models:
    types.add "  " & m.name & star & " = object\n"
    if m.fields.len == 0: types.add "    discard\n"
    for f in m.fields: types.add "    " & f.name & "*: " & fieldType(f) & "\n"
  result = parseStmt(types)
  result.add newProc(pub(name & "Model"), @[ident(modelName)] & params, fill)
  result.add parseStmt("proc " & name & "View" & star & "(model: " & modelName & "): View =\n" &
    "  var top: seq[View]\n" & viewCode(root, "model", "top", 1) & "  top[0]\n")
  result.add newProc(pub(name), @[ident"View"] & params,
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
  result.add parseStmt("const " & name & "Shape" & star & " = Shape(name: " & newLit(name).repr & ", models: " &
                       models & ", body: " & shapeCode(root) & ")")

macro component*(def: untyped): untyped =
  ## {.component.} on a proc returning View; see above.
  viewComponent(def, anyChild = true)
