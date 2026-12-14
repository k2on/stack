## The fact log: an append-only list of (entity, attribute, value) facts, the patches that copy it from one peer to
## another, and their wire format.
##
## An app runs on it the Elm way: the log is the model, a Msg says what happened, update applies it, and views read
## the latest facts. Every package's messages are the same kind of thing, the facts they record:
##
##   const path* = attribute[string]("router/path")
##   proc navigate*(to: string): Msg = path.msg(to)     # a message
##   db = db.update(navigate("/text"))                  # the update
##   db.latest(path, "/")                               # what a view reads
import std/[options, strutils]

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

  Patch* = object
    ## The facts of a log from position `start` on. `id` names the log, so a replica can tell a new log (e.g. after a
    ## page reload) from the one it holds.
    id*: uint64
    start*: int
    datoms*: seq[Datom]

  MessageKind* = enum mkPull, mkPatch
  Message* = object
    ## What peers send each other: a request for the whole log, or part of one.
    case kind*: MessageKind
    of mkPull: discard
    of mkPatch: patch*: Patch

  Source* = object
    ## The log being shared. Each update returns the patch to send.
    id*: uint64
    db*: Db

  Replica* = object
    ## A copy of another log, kept up to date by applying its patches.
    id*: uint64
    db*: Db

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

proc get*(db: Db, e: Entity, a: string): Option[Value] =
  for v in db.history(e, a): return some(v)
  none(Value)

# ---- messages ----

type
  Attribute*[T: string | int64 | bool] = object
    ## An attribute whose values are T, so messages and reads are typed. Its name is namespaced by its package,
    ## e.g. router/path.
    name*: string
    entity*: Entity  ## whose: 0, the app, unless it is about something in the app

  Msg* = object
    ## Something that happened, as the facts it records. Every message in an app has this one shape, whichever
    ## package makes it.
    facts*: seq[Datom]

proc attribute*[T](name: string, entity: Entity = 0): Attribute[T] = Attribute[T](name: name, entity: entity)

proc toProp*[T](a: Attribute[T]): string = a.name
  ## The attribute as a view's prop: its name, so a picker can choose it.

proc msg*[T](a: Attribute[T], v: T): Msg =
  ## A message that sets the attribute to v.
  Msg(facts: @[datom(a.entity, a.name, value(v))])

proc `&`*(x, y: Msg): Msg =
  ## Both messages as one, applied together.
  Msg(facts: x.facts & y.facts)

proc update*(db: Db, m: Msg): Db =
  ## The update: the log with the message's facts.
  db.transact(m.facts)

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

proc patch*(db: Db, id: uint64, start: int): Patch =
  Patch(id: id, start: start, datoms: if start <= db.datoms.len: db.datoms[start .. ^1] else: @[])

proc pull*(): Message = Message(kind: mkPull)
proc message*(p: Patch): Message = Message(kind: mkPatch, patch: p)

# ---- peers ----

proc update*(s: Source, f: proc (db: Db): Db): (Source, Message) =
  let next = Source(id: s.id, db: f(s.db))
  (next, message(next.db.patch(s.id, s.db.datoms.len)))

proc answer*(s: Source, m: Message): Option[Message] =
  case m.kind
  of mkPull: some(message(s.db.patch(s.id, 0)))
  of mkPatch: none(Message)

proc apply*(r: Replica, p: Patch): Replica =
  ## Patches for another log only apply from the start; patches that would leave a gap are ignored.
  let base = if p.id == r.id: r.db.datoms.len else: 0
  if p.start > base: return r
  result = Replica(id: p.id)
  if p.id == r.id: result.db.datoms = r.db.datoms[0 ..< p.start]
  result.db.datoms.add p.datoms

proc receive*(r: Replica, m: Message): Replica =
  case m.kind
  of mkPatch: r.apply(m.patch)
  of mkPull: r

# ---- wire format ----
# pull\n, or patch\t<id>\t<start>\n then one <e>\t<a>\t<type><value>\n per fact, where type is s, i or b and
# backslash, tab and newline in text are escaped.

proc escape(s: string): string =
  s.multiReplace(("\\", "\\\\"), ("\t", "\\t"), ("\n", "\\n"))

proc unescape(s: string): string =
  var parts: seq[string]
  for p in s.split("\\\\"): parts.add p.multiReplace(("\\t", "\t"), ("\\n", "\n"))
  parts.join("\\")

proc encode*(m: Message): string =
  if m.kind == mkPull: return "pull\n"
  result = "patch\t" & $m.patch.id & "\t" & $m.patch.start & "\n"
  for d in m.patch.datoms:
    let v = case d.v.kind
      of vkStr: "s" & escape(d.v.s)
      of vkInt: "i" & $d.v.i
      of vkBool: "b" & $d.v.b
    result.add $d.e & "\t" & escape(d.a) & "\t" & v & "\n"

proc parseDigits(s: string, start: int, limit: uint64, res: var uint64): bool =
  ## Decimal digits only, at least one, no greater than limit.
  if start >= s.len: return false
  var n = 0'u64
  for k in start ..< s.len:
    if s[k] notin {'0'..'9'}: return false
    let d = uint64(ord(s[k]) - ord('0'))
    if n > (limit - d) div 10: return false
    n = n * 10 + d
  res = n
  true

proc parseU64(s: string, res: var uint64): bool =
  ## As Rust's str::parse::<u64>: an optional +, then digits.
  parseDigits(s, (if s.len > 0 and s[0] == '+': 1 else: 0), high(uint64), res)

proc parseI64(s: string, res: var int64): bool =
  ## As Rust's str::parse::<i64>: an optional sign, then digits, without overflow.
  let negative = s.len > 0 and s[0] == '-'
  let start = if s.len > 0 and s[0] in {'+', '-'}: 1 else: 0
  var n: uint64
  if negative:
    if not parseDigits(s, start, uint64(high(int64)) + 1, n): return false
    res = if n == uint64(high(int64)) + 1: low(int64) else: -int64(n)
  else:
    if not parseDigits(s, start, uint64(high(int64)), n): return false
    res = int64(n)
  true

proc textLines(s: string): seq[string] =
  ## As Rust's str::lines: split on \n, drop one trailing \r per line and the empty piece after a final \n.
  if s.len == 0: return
  result = s.split('\n')
  if s.endsWith('\n'): result.setLen(result.len - 1)
  for line in result.mitems:
    if line.endsWith('\r'): line.setLen(line.len - 1)

proc decode*(s: string): Option[Message] =
  let lines = textLines(s)
  if lines.len == 0: return none(Message)
  if lines[0] == "pull": return some(pull())
  if not lines[0].startsWith("patch\t"): return none(Message)
  let header = lines[0]["patch\t".len .. ^1]
  let tab = header.find('\t')
  if tab < 0: return none(Message)
  var id, start: uint64
  if not parseU64(header[0 ..< tab], id) or not parseU64(header[tab + 1 .. ^1], start) or start > uint64(high(int)):
    return none(Message)
  var p = Patch(id: id, start: int(start))
  for line in lines[1 .. ^1]:
    let fields = line.split('\t', maxsplit = 2)
    if fields.len < 3 or fields[2].len == 0: return none(Message)
    var d = Datom(a: unescape(fields[1]))
    if not parseU64(fields[0], d.e): return none(Message)
    let rest = fields[2][1 .. ^1]
    case fields[2][0]
    of 's': d.v = value(unescape(rest))
    of 'i':
      var i: int64
      if not parseI64(rest, i): return none(Message)
      d.v = value(i)
    of 'b':
      if rest == "true": d.v = value(true)
      elif rest == "false": d.v = value(false)
      else: return none(Message)
    else: return none(Message)
    p.datoms.add d
  some(message(p))
