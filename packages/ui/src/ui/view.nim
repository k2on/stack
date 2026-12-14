## Views as data: a kind, string props and children. Platforms render them with rules, tried in order; the first
## that knows a view's kind renders it.
##
## ui knows no particular view. Packages declare primitives, each a kind of view with props and child views:
##
##   primitive text(value: string, size: Option[int])
##   primitive vstack(children: varargs[View])
##   primitive link(to: string, child: View)      # in router
##
## Props are string or int; Option[...] makes one optional, given by name: text("Hi", size = 24). Views follow the
## props, and a varargs[View] last takes the rest. A primitive is a macro that builds the View, so a varargs child
## list can hold if, case and for:
##   vstack(text("A"), if done: text("✓") else: text("…"), for i in 0 ..< 3: text($i))
## A string prop can be given anything with a `toProp` proc turning it into one (router's routes have one).
import std/[macros, macrocache, options, sequtils, strutils]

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

proc has*(v: View, key: string): bool = v.props.anyIt(it[0] == key)

proc render*(rules: openArray[Rule], view: View): string =
  let all = @rules
  proc renderChild(child: View): string = render(all, child)
  for rule in rules:
    let html = rule(view, renderChild)
    if html.isSome: return html.get
  raise newException(ValueError, "no renderer for " & view.kind)

proc toProp*(s: string): string = s
proc toProp*(n: int): string = $n

proc addView*(views: var seq[View], view: View) = views.add view
proc addView*(views: var seq[View], more: openArray[View]) = views.add more

# ---- declaring primitives ----

type
  ParamKind* = enum pkProp, pkView, pkViews  ## a prop, one child view, the rest of the children
  Param* = object
    name*: string
    kind*: ParamKind
    typ*: string       ## for a prop: "string" or "int"
    optional*: bool    ## for a prop: given by name, or left out

const primitives = CacheTable"stack.primitives"  # name: its params, as (name, kind, typ, optional) tuples
const primitiveNames = CacheSeq"stack.primitiveNames"

proc isPrimitive*(name: string): bool {.compileTime.} = primitives.hasKey(name)

proc primitiveList*(unused: string): seq[string] {.compileTime.} =
  ## The declared primitives. (It takes an argument because, with none, Nim would work it out once, before other
  ## packages declare theirs.)
  for name in primitiveNames: result.add name.strVal

proc paramsOf*(name: string): seq[Param] {.compileTime.} =
  for p in primitives[name]:
    result.add Param(name: p[0].strVal, kind: ParamKind(p[1].intVal), typ: p[2].strVal, optional: p[3].boolVal)

proc bindArgs*(call: NimNode, params: seq[Param]): seq[(Param, NimNode)] {.compileTime.} =
  ## Each argument of a call to a primitive with its param, in the params' order. Named arguments go to their
  ## param, the rest in order to the params that aren't optional, and a varargs[View] takes what is left.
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
  if next < positional.len: error(usage, positional[next])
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

proc buildView*(kind: string, call: NimNode): NimNode {.compileTime.} =
  ## The View a call to a primitive builds. Used by the macros `primitive` declares.
  let kids = genSym(nskVar, "kids")
  var props = nnkBracket.newTree()
  var body = newStmtList(nnkVarSection.newTree(newIdentDefs(kids, nnkBracketExpr.newTree(ident"seq", bindSym"View"))))
  for (p, arg) in bindArgs(call, paramsOf(kind)):
    case p.kind
    of pkProp: props.add nnkTupleConstr.newTree(newLit(p.name), newCall(ident"toProp", arg))
    of pkView: body.add newCall(bindSym"addView", kids, arg)
    of pkViews: body.add collect(arg, kids)
  body.add nnkObjConstr.newTree(bindSym"View", newColonExpr(ident"kind", newLit(kind)),
    newColonExpr(ident"props", prefix(props, "@")), newColonExpr(ident"children", kids))
  nnkBlockExpr.newTree(newEmptyNode(), body)

macro primitive*(head: untyped): untyped =
  ## primitive name(prop: string, other: Option[int], child: View, children: varargs[View]): declares a kind of
  ## view and defines the macro name(...), which builds it.
  if head.kind notin {nnkCall, nnkObjConstr} or head[0].kind != nnkIdent:
    error("expected primitive name(param: Type, ...)", head)
  let name = head[0].strVal
  var params = nnkBracket.newTree()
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
    if t.eqIdent("string") or t.eqIdent("int"): typ = t.strVal
    elif t.eqIdent("View"): pk = pkView
    elif t.kind == nnkBracketExpr and t[0].eqIdent("varargs") and t[1].eqIdent("View"): pk = pkViews
    else: error("a primitive's params are string, int, Option of those, View or varargs[View]", p[1])
    if optional and pk != pkProp: error("only props can be optional", p[1])
    if not optional:
      if pk < seen or seen == pkViews: error("props come first, then views, then one varargs[View]", p)
      seen = pk
    params.add nnkTupleConstr.newTree(newLit(p[0].strVal), newLit(ord(pk)), newLit(typ), newLit(optional))
  primitives[name] = params
  primitiveNames.add newLit(name)
  # macro name*(args: varargs[untyped]): View = buildView(name, <the call>)
  let call = ident"call"
  result = newProc(postfix(ident(name), "*"),
    [bindSym"View", newIdentDefs(ident"args", nnkBracketExpr.newTree(ident"varargs", ident"untyped"))],
    newStmtList(
      newVarStmt(call, newCall(bindSym"newCall", newCall(bindSym"ident", newLit(name)))),
      nnkForStmt.newTree(ident"a", newCall(bindSym"children", ident"args"), newCall(bindSym"add", call, ident"a")),
      newCall(bindSym"copyLineInfo", call, ident"args"),
      newCall(bindSym"buildView", newLit(name), call)),
    nnkMacroDef)
