## Attributes: typed names for the log's attributes, declared with `schema`, so messages and reads are typed and an
## attribute that isn't declared doesn't compile.
import std/[macros, options]
import log

type
  Attribute*[T: string | int64 | bool] = object
    ## An attribute whose values are T, so messages and reads are typed. Its name is namespaced by its package,
    ## e.g. router/path.
    name*: string
    entity*: Entity  ## whose: 0, the app, unless it is about something in the app

proc attributeNamed*[T](name: string, entity: Entity = 0): Attribute[T] = Attribute[T](name: name, entity: entity)
  ## The attribute with a name from outside the code, e.g. one a view's prop carries. Code declares its attributes
  ## with `schema`.

type Ref*[T] = distinct Entity
  ## An entity of kind T, e.g. a Ref[Todo]: its id, typed, so only T's attributes go on it. The kind is only in the
  ## code; in the log an entity is just its id, and it is a todo because it has todo attributes.

proc `==`*[T](x, y: Ref[T]): bool = Entity(x) == Entity(y)
proc `$`*[T](r: Ref[T]): string = $Entity(r)

proc newRef*[T](): Ref[T] = Ref[T](newEntity())
  ## A new entity of kind T.

var declared {.compileTime.}: seq[string]

proc attributeDef(namespace: string, def: NimNode): (NimNode, NimNode, string) =
  ## name: type, as its identifier, its type and the name it's stored as.
  if def.kind != nnkCall or def.len != 2 or def[0].kind != nnkIdent or def[1].kind != nnkStmtList:
    error("expected name: type", def)
  let name = namespace & "/" & def[0].strVal
  if name in declared: error("attribute " & name & " is declared twice", def)
  declared.add name
  (def[0], def[1][0], name)

macro schema*(namespace: static string, body: untyped): untyped =
  ## Declares attributes: `schema "docs": theme: string` makes the constant `theme`, an Attribute[string] of the app
  ## stored as docs/theme. A kind of entity has its own, under its name:
  ##
  ##   schema "todo":
  ##     Todo:
  ##       title: string     # t.title, for a t: Ref[Todo], stored as todo/title
  ##       done: bool
  ##     filter: string      # the app's
  ##
  ## Code names attributes by these, so one that isn't declared doesn't compile (nor one on the wrong kind of
  ## entity), and neither does one declared twice.
  result = newStmtList()
  for def in body:
    if def.kind == nnkCommentStmt: continue
    if def.kind == nnkCall and def.len == 2 and def[1].kind == nnkStmtList and def[1].len > 0 and
       def[1][0].kind in {nnkCall, nnkCommentStmt}:
      # Kind: its attributes, as procs on Ref[Kind], and attributes(Kind), their names
      let kind = def[0]
      var names = nnkBracket.newTree()
      result.add quote do:
        type `kind`* = object
      for inner in def[1]:
        if inner.kind == nnkCommentStmt: continue
        let (id, typ, name) = attributeDef(namespace, inner)
        names.add newLit(name)
        let fn = postfix(id, "*")
        result.add quote do:
          proc `fn`(r: Ref[`kind`]): Attribute[`typ`] = attributeNamed[`typ`](`name`, Entity(r))
      result.add quote do:
        proc attributes*(t: typedesc[`kind`]): seq[string] = @`names`
    else:
      let (id, typ, name) = attributeDef(namespace, def)
      let c = postfix(id, "*")
      result.add quote do:
        const `c` = attributeNamed[`typ`](`name`)

proc all*[T](db: Db, kind: typedesc[T]): seq[Ref[T]] =
  ## Every entity of the kind: those with any of its attributes.
  mixin attributes
  for e in db.entities(attributes(T)): result.add Ref[T](e)

proc toProp*[T](a: Attribute[T]): string = a.name
  ## The attribute as a view's prop: its name, so a picker can choose it.

proc msg*[T](a: Attribute[T], v: T): Msg =
  ## A message that sets the attribute to v.
  Msg(facts: @[datom(a.entity, a.name, value(v))])

proc latest*[T](db: Db, a: Attribute[T]): Option[T] =
  ## The attribute's latest value, if it has one of type T.
  for v in db.history(a.entity, a.name):
    when T is string:
      if v.kind == vkStr: return some(v.s)
    elif T is int64:
      if v.kind == vkInt: return some(v.i)
    else:
      if v.kind == vkBool: return some(v.b)
    return none(T)
  none(T)

proc latest*[T](db: Db, a: Attribute[T], default: T): T =
  ## The attribute's latest value, or default.
  db.latest(a).get(default)

