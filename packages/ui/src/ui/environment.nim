## The environment, as in SwiftUI: named values that flow down the view tree. A view reads the nearest value set
## above it, or the key's default. A theme is a few of these, set around the app and overridden where needed:
##
##   environmentKey headingStyle: TextStyle = title      # declares a key: its type and default
##
##   vstack(...).environment(headingStyle, largeTitle)  # sets it for the stack and everything inside
##   text("Docs").font(env(headingStyle))               # reads it, anywhere a prop goes
##
## Keys are strings, ints or prop enums. In SwiftUI each is an EnvironmentKey, set with .environment(\.key, ...)
## and read with @Environment(\.key). On the web, `resolve` puts the values in before rendering.
import std/[macros, macrocache, tables]
import view

type
  EnvKey*[T] = object
    name*: string
  EnvRef*[T] = object
    name*: string
  EnvironmentKey* = object
    name*: string
    typ*: string       ## "string", "int" or a prop enum
    default*: string   ## as a prop

const envMarker* = "\x1Benv:"  ## how a prop that reads the environment holds the key, until `resolve`

var environmentKeys*: seq[EnvironmentKey]  ## every declared key, for platforms that declare them (SwiftUI)

proc env*[T](key: EnvKey[T]): EnvRef[T] = EnvRef[T](name: key.name)
proc toProp*[T](r: EnvRef[T]): string = envMarker & r.name

proc register*(name, typ, default: string) = environmentKeys.add EnvironmentKey(name: name, typ: typ, default: default)

const keys = CacheTable"stack.environment"  # name: its type

proc envType*(name: string): string {.compileTime.} =
  ## A declared key's type, or "" if it isn't one.
  if keys.hasKey(name): keys[name].strVal else: ""

proc envRead*(n: NimNode): string {.compileTime.} =
  ## The key a prop reads, if it is env(key); else "".
  if n.kind in {nnkCall, nnkCommand} and n.len == 2 and n[0].eqIdent("env") and n[1].kind == nnkIdent: n[1].strVal
  else: ""

macro environmentKey*(name: untyped, body: untyped): untyped =
  ## environmentKey name: Type = default
  let decl = if body.kind == nnkStmtList and body.len == 1: body[0] else: body
  if name.kind != nnkIdent or decl.kind != nnkAsgn or decl[0].kind != nnkIdent:
    error("expected environmentKey name: Type = default", body)
  let typ = decl[0].strVal
  let default = if decl[1].kind == nnkIdent: newDotExpr(decl[0], decl[1]) else: decl[1]  # an enum's value, qualified
  keys[name.strVal] = newLit(typ)
  result = newStmtList(
    newConstStmt(postfix(name, "*"), nnkObjConstr.newTree(nnkBracketExpr.newTree(bindSym"EnvKey", decl[0]),
                                                          newColonExpr(ident"name", newLit(name.strVal)))),
    newCall(bindSym"register", newLit(name.strVal), newLit(typ), propCode(typ, default)))

macro environment*(view, key, value: untyped): untyped =
  ## view.environment(key, value): the view, with key set to value for it and everything inside.
  if key.kind != nnkIdent or envType(key.strVal) == "": error("expected a key declared with environmentKey", key)
  let typ = envType(key.strVal)
  let given = genSym(nskLet, "given")
  let typed = genSym(nskLet, "value")
  let v = genSym(nskVar, "view")
  # the value is checked against the key's type; env(other) must read a key of the same type
  let reads = envRead(value) != ""
  let checked = if reads: nnkDiscardStmt.newTree(newEmptyNode())
                else: nnkLetSection.newTree(newIdentDefs(typed, ident(typ), value))
  nnkBlockExpr.newTree(newEmptyNode(), newStmtList(
    newLetStmt(given, view),
    checked,
    newVarStmt(v, newCall(bindSym"View", given)),
    newCall(bindSym"add", newDotExpr(v, ident"modifiers"), nnkObjConstr.newTree(bindSym"Modifier",
      newColonExpr(ident"name", newLit("environment")),
      newColonExpr(ident"props", prefix(nnkBracket.newTree(
        nnkTupleConstr.newTree(newLit("key"), newLit(key.strVal)),
        nnkTupleConstr.newTree(newLit("value"), propCode(typ, if reads: value else: typed))), "@")),
      newColonExpr(ident"inherited", newLit(true)))),
    newCall(newCall(ident"typeof", given), v)))

proc resolve*(view: View, values: Table[string, string] = initTable[string, string]()): View =
  ## The view with every prop that reads the environment given its value: the nearest set above it, or the key's
  ## default. For platforms without an environment of their own (the web).
  var values = values
  if values.len == 0:
    for k in environmentKeys: values[k.name] = k.default
  proc value(values: Table[string, string], prop: string): string =
    if prop.len > envMarker.len and prop[0 ..< envMarker.len] == envMarker: values.getOrDefault(prop[envMarker.len .. ^1])
    else: prop
  result = view
  # values set on this view apply to it too; the last modifier is the outermost, so a closer one wins
  for i in countdown(result.modifiers.high, 0):
    if result.modifiers[i].name == "environment":
      for p in result.modifiers[i].props.mitems: p[1] = value(values, p[1])
      values[result.modifiers[i].prop("key")] = result.modifiers[i].prop("value")
  for m in result.modifiers.mitems:
    for p in m.props.mitems: p[1] = value(values, p[1])
  for p in result.props.mitems: p[1] = value(values, p[1])
  for c in result.children.mitems: c = resolve(c, values)
