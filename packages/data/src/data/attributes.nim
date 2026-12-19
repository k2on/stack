## Attributes: typed names for the log's attributes, declared with `schema`, so messages and reads are typed and an
## attribute that isn't declared doesn't compile.
##
## An attribute names what a fact says, never whose it is: the entity is a separate thing, given beside it. An
## attribute of the app's is about entity 0; an attribute of a kind of entity (a Todo's title) is given with the
## entity it is about, so "the title attribute" and "this todo's title" stay two values, not one.
import std/[macros, options]
import log

type
  Attribute*[T: string | int64 | bool] = object
    ## An attribute of the app's whose values are T, so messages and reads are typed. Its name is namespaced by its
    ## package, e.g. router/location.
    name*: string
  Field*[K; T: string | int64 | bool] = object
    ## An attribute of entities of kind K whose values are T: Todo.title is a Field[Todo, string]. It goes only on a
    ## Ref[K].
    name*: string

proc attributeNamed*[T](name: string): Attribute[T] = Attribute[T](name: name)
  ## The attribute with a name from outside the code, e.g. one a view's prop carries. Code declares its attributes
  ## with `schema`.

type Ref*[K] = distinct Entity
  ## An entity of kind K, e.g. a Ref[Todo]: its id, typed, so only K's attributes go on it. The kind is only in the
  ## code; in the log an entity is just its id, and it is a todo because it has todo attributes.

proc `==`*[K](x, y: Ref[K]): bool = Entity(x) == Entity(y)
proc `$`*[K](r: Ref[K]): string = $Entity(r)

proc newRef*[K](): Ref[K] = Ref[K](newEntity())
  ## A new entity of kind K.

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
  ##       title: string     # Todo.title, a Field[Todo, string], stored as todo/title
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
      # Kind: its attributes, as Kind.name, and attributes(Kind), their names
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
          proc `fn`(k: typedesc[`kind`]): Field[`kind`, `typ`] = Field[`kind`, `typ`](name: `name`)
      result.add quote do:
        proc attributes*(t: typedesc[`kind`]): seq[string] = @`names`
    else:
      let (id, typ, name) = attributeDef(namespace, def)
      let c = postfix(id, "*")
      result.add quote do:
        const `c` = attributeNamed[`typ`](`name`)

proc all*[K](db: Db, kind: typedesc[K]): seq[Ref[K]] =
  ## Every entity of the kind: those with any of its attributes.
  mixin attributes
  for e in db.entities(attributes(K)): result.add Ref[K](e)

proc toProp*[T](a: Attribute[T]): string = a.name
  ## The attribute as a view's prop: its name, so a picker can choose it.

proc fact[T](e: Entity, name: string, v: T): Msg = Msg(facts: @[datom(e, name, value(v))])

proc msg*[T](a: Attribute[T], v: T): Msg = fact(0, a.name, v)
  ## A message that sets the app's attribute to v.

proc msg*[K, T](f: Field[K, T], r: Ref[K], v: T): Msg = fact(Entity(r), f.name, v)
  ## A message that sets the entity's attribute to v.

proc typed[T](db: Db, e: Entity, name: string): Option[T] =
  ## The latest value of the entity's attribute, if it is a T.
  for v in db.history(e, name):
    when T is string:
      if v.kind == vkStr: return some(v.s)
    elif T is int64:
      if v.kind == vkInt: return some(v.i)
    else:
      if v.kind == vkBool: return some(v.b)
    return none(T)
  none(T)

proc latest*[T](db: Db, a: Attribute[T]): Option[T] = typed[T](db, 0, a.name)
  ## The app's attribute's latest value, if it has one of type T.

proc latest*[T](db: Db, a: Attribute[T], default: T): T = db.latest(a).get(default)
  ## The app's attribute's latest value, or default.

proc newest*[T](db: Db, a: Attribute[T]): int = db.newest(0, a.name)
  ## Where in the log the app's attribute's latest fact is, or -1 if it has none.

proc latest*[K, T](db: Db, r: Ref[K], f: Field[K, T]): Option[T] = typed[T](db, Entity(r), f.name)
  ## The entity's attribute's latest value, if it has one of type T.

proc latest*[K, T](db: Db, r: Ref[K], f: Field[K, T], default: T): T = db.latest(r, f).get(default)
  ## The entity's attribute's latest value, or default.

runnableExamples:
  import std/options, data
  schema "example":
    Todo:
      title: string
      done: bool
    filter: string
  let t = newRef[Todo]()
  let db = Db().update(Todo.title.msg(t, "Write") & Todo.done.msg(t, false) & filter.msg("all"))
  doAssert db.latest(t, Todo.title) == some("Write")
  doAssert db.latest(t, Todo.done, true) == false
  doAssert db.latest(filter, "") == "all"
  doAssert db.all(Todo) == @[t]
  doAssert not compiles(db.latest(filter, Todo.title))  # a Todo's attribute goes on a Ref[Todo]
