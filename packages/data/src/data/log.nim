## The log: an append-only list of (entity, attribute, value) facts, and the messages that add to it. It knows
## nothing of attribute types, peers or formats: those are attributes, sync, wire and binary.
import std/[options, sysrand]

type
  Entity* = uint64

  ValueKind* = enum vkStr, vkInt, vkBool
  Value* = object
    case kind*: ValueKind
    of vkStr: s*: string
    of vkInt: i*: int64
    of vkBool: b*: bool

  Datom* = object
    e*: Entity
    a*: string
    v*: Value

  Db* = object
    datoms*: seq[Datom]

proc value*(s: string): Value = Value(kind: vkStr, s: s)
proc value*(i: int64): Value = Value(kind: vkInt, i: i)
proc value*(b: bool): Value = Value(kind: vkBool, b: b)

proc `==`*(x, y: Value): bool =
  if x.kind != y.kind: return false
  case x.kind
  of vkStr: x.s == y.s
  of vkInt: x.i == y.i
  of vkBool: x.b == y.b

proc `$`*(v: Value): string =
  case v.kind
  of vkStr: v.s
  of vkInt: $v.i
  of vkBool: $v.b

proc datom*(e: Entity, a: string, v: Value): Datom = Datom(e: e, a: a, v: v)

# ---- the log ----

proc transact*(db: Db, facts: openArray[Datom]): Db =
  result = db
  result.datoms.add facts

iterator history*(db: Db, e: Entity, a: string): Value =
  ## The values of an attribute, newest first.
  for i in countdown(db.datoms.high, 0):
    if db.datoms[i].e == e and db.datoms[i].a == a: yield db.datoms[i].v

proc newest*(db: Db, e: Entity, a: string): int =
  ## Where in the log the attribute's latest fact is, or -1 if it has none: which of two facts came last.
  for i in countdown(db.datoms.high, 0):
    if db.datoms[i].e == e and db.datoms[i].a == a: return i
  -1

proc get*(db: Db, e: Entity, a: string): Option[Value] =
  for v in db.history(e, a): return some(v)
  none(Value)

proc newEntity*(): Entity =
  ## A new entity's id: random, so ids made apart (on two devices, say) don't clash. Never 0, the app.
  while result == 0:
    for b in urandom(8): result = (result shl 8) or Entity(b)

iterator entities*(db: Db, attributes: openArray[string]): Entity =
  ## Each entity with any of the attributes, in the order they first appear.
  var seen: seq[Entity]
  for d in db.datoms:
    if d.a in attributes and d.e notin seen:
      seen.add d.e
      yield d.e

# ---- messages ----

type Msg* = object
  ## Something that happened, as the facts it records. Every message in an app has this one shape, whichever
  ## package makes it.
  facts*: seq[Datom]

proc `&`*(x, y: Msg): Msg =
  ## Both messages as one, applied together.
  Msg(facts: x.facts & y.facts)

proc update*(db: Db, m: Msg): Db =
  ## The update: the log with the message's facts.
  db.transact(m.facts)

