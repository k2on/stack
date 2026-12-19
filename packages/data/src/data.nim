## The fact log: an append-only list of (entity, attribute, value) facts, the patches that copy it from one peer to
## another, and their wire format.
##
## An app runs on it the Elm way, as in Crux: the log is the model, a Msg says what happened, update applies it, and
## views read the latest facts. A Core holds the log for a platform's shell (see the end). Every package's messages are the same kind of thing, the facts they record:
##
##   schema "router":
##     location: string                                     # an Attribute[string], stored as router/location
##   proc navigate*(to: string): Msg = location.msg(to)     # a message
##   db = db.update(navigate("/text"))                      # the update
##   db.latest(location, "/")                               # what a view reads
import std/[macros, options, strutils, sysrand]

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

proc attributeNamed*[T](name: string, entity: Entity = 0): Attribute[T] = Attribute[T](name: name, entity: entity)
  ## The attribute with a name from outside the code, e.g. one a view's prop carries. Code declares its attributes
  ## with `schema`.

type Ref*[T] = distinct Entity
  ## An entity of kind T, e.g. a Ref[Todo]: its id, typed, so only T's attributes go on it. The kind is only in the
  ## code; in the log an entity is just its id, and it is a todo because it has todo attributes.

proc `==`*[T](x, y: Ref[T]): bool = Entity(x) == Entity(y)
proc `$`*[T](r: Ref[T]): string = $Entity(r)

proc newEntity*(): Entity =
  ## A new entity's id: random, so ids made apart (on two devices, say) don't clash. Never 0, the app.
  while result == 0:
    for b in urandom(8): result = (result shl 8) or Entity(b)

proc newRef*[T](): Ref[T] = Ref[T](newEntity())
  ## A new entity of kind T.

iterator entities*(db: Db, attributes: openArray[string]): Entity =
  ## Each entity with any of the attributes, in the order they first appear.
  var seen: seq[Entity]
  for d in db.datoms:
    if d.a in attributes and d.e notin seen:
      seen.add d.e
      yield d.e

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

# ---- binary format ----
# What crosses to a native shell, as small and quick to read as it can be: no field names or tags, as both sides
# are generated from one schema. An unsigned int is a varint (7 bits a byte, low first, the high bit set on all but
# the last), a signed one zigzag first (so small negatives stay small), a bool one byte, a string its byte length
# then its UTF-8 (an enum its name, so), a list its length then its items, and an object its fields in order. A Msg
# is its facts' count, then each fact's entity, attribute and value, the value a tag byte (0 string, 1 int, 2 bool)
# then the value.

proc putVarint*(b: var string, x: uint64) =
  var x = x
  while x >= 0x80:
    b.add char(x and 0x7f or 0x80)
    x = x shr 7
  b.add char(x)

proc putInt*(b: var string, x: int64) = b.putVarint(cast[uint64](x shl 1) xor cast[uint64](x shr 63))
proc putBool*(b: var string, x: bool) = b.add char(ord(x))
proc putString*(b: var string, s: string) =
  b.putVarint(uint64(s.len))
  b.add s

proc putBinary*[T](b: var string, x: T) =
  ## x in the binary format: a string, bool, integer, enum (its name, as a string), seq of these, or object or tuple
  ## of these.
  when T is string: b.putString(x)
  elif T is bool: b.putBool(x)
  elif T is enum: b.putString($x)
  elif T is SomeInteger: b.putInt(int64(x))
  elif T is seq:
    b.putVarint(uint64(x.len))
    for item in x: b.putBinary(item)
  elif T is object or T is tuple:
    for f in fields(x): b.putBinary(f)
  else: {.error: "no binary format for " & $T.}

type Encoded* = distinct string
  ## Bytes already in the binary format, written as they are: a view model encoded by hand (router's screen).
proc `==`*(a, b: Encoded): bool {.borrow.}
proc putBinary*(b: var string, x: Encoded) = b.add string(x)

proc binary*[T](x: T): string =
  ## x in the binary format.
  result.putBinary(x)

proc putBinary*(b: var string, m: Msg) =
  b.putVarint(uint64(m.facts.len))
  for d in m.facts:
    b.putVarint(d.e)
    b.putString(d.a)
    case d.v.kind
    of vkStr:
      b.add '\0'
      b.putString(d.v.s)
    of vkInt:
      b.add '\1'
      b.putInt(d.v.i)
    of vkBool:
      b.add '\2'
      b.putBool(d.v.b)

when not defined(js):
  # reading takes raw bytes from a native shell, which the JavaScript backend has none of
  type Reader* = object
    ## Reads the binary format from bytes it doesn't own; `ok` turns false, for good, at the first bad or missing byte.
    data*: ptr UncheckedArray[byte]
    len*, at*: int
    ok*: bool

  proc reader*(data: pointer, len: int): Reader = Reader(data: cast[ptr UncheckedArray[byte]](data), len: len, ok: true)

  proc getByte(r: var Reader): byte =
    if r.at >= r.len:
      r.ok = false
      return 0
    result = r.data[r.at]
    inc r.at

  proc getVarint*(r: var Reader): uint64 =
    for shift in countup(0, 63, 7):
      let b = r.getByte
      result = result or (uint64(b and 0x7f) shl shift)
      if (b and 0x80) == 0: return
    r.ok = false

  proc getInt*(r: var Reader): int64 =
    let z = r.getVarint
    cast[int64](z shr 1) xor -cast[int64](z and 1)

  proc getBool*(r: var Reader): bool =
    case r.getByte
    of 0: false
    of 1: true
    else:
      r.ok = false
      false

  proc getString*(r: var Reader): string =
    let n = r.getVarint
    if not r.ok or n > uint64(r.len - r.at):
      r.ok = false
      return ""
    result = newString(int(n))
    if n > 0: copyMem(addr result[0], addr r.data[r.at], int(n))
    r.at += int(n)

  proc getMsg*(r: var Reader): Option[Msg] =
    ## A Msg in the binary format, or none if the bytes aren't one.
    let n = r.getVarint
    var m: Msg
    for _ in 0'u64 ..< n:
      if not r.ok: break
      var d = Datom(e: r.getVarint, a: r.getString)
      case r.getByte
      of 0: d.v = value(r.getString)
      of 1: d.v = value(r.getInt)
      of 2: d.v = value(r.getBool)
      else: r.ok = false
      m.facts.add d
    if r.ok and r.at == r.len: some(m) else: none(Msg)

# ---- the core ----
# The app's core, the same on every platform, as in Crux: it holds the app's data, applies messages to it, and asks
# the platform's shell to do what follows from them (its effects), as requests the shell carries out: the core does
# no I/O of its own. The only request so far is render, the view model changed, which the shell shows; another kind
# would carry what to do, and its result would come back to the core as a message. A shell in the same process (the
# web app, the terminal) calls it directly; a native one (SwiftUI, Compose) goes through C functions, with messages,
# requests and view models in the binary format:
#
#   const uint8_t *core_update(const uint8_t *msg, size_t len, size_t *out_len);  // the requests; valid until the
#                                                                                 // next core_update
#   const uint8_t *core_view(size_t *len);                                        // valid until the next core_update

type
  RequestKind* = enum
    render  ## the view model changed: the shell shows core.view
  Request* = object
    ## What the core asks the shell to do. In the binary format, its kind's name, as a string; a kind that carries
    ## more would have it follow.
    kind*: RequestKind
  Core*[M] = object
    source*: Source       ## the data, and its log for peers such as the devtools
    patch*: Message       ## the last update's change to the log, for peers
    view: proc (db: Db): M
    shown: M

proc renders*(requests: openArray[Request]): bool =
  ## Whether the core asks the shell to show its view model again.
  for r in requests:
    if r.kind == render: return true

proc initCore*[M](view: proc (db: Db): M, id = 0'u64): Core[M] =
  ## A core with no data yet, whose view model comes from its data through view.
  result = Core[M](source: Source(id: id), view: view)
  result.shown = view(result.source.db)

proc db*[M](c: Core[M]): Db = c.source.db

proc view*[M](c: Core[M]): M = c.shown
  ## The view model, for the shell to show.

proc update*[M](c: var Core[M], m: Msg): seq[Request] =
  ## Applies the message to the data and returns what the core asks the shell to do: render if the view model
  ## changed.
  let (next, patch) = c.source.update(proc (db: Db): Db = db.update(m))
  c.source = next
  c.patch = patch
  let shown = c.view(next.db)
  if not (shown == c.shown):  # data's ==, which != (system's) would look for where this is instantiated
    c.shown = shown
    result.add Request(kind: render)

when not defined(js):
  proc update*[M](c: var Core[M], msg: pointer, len: int): seq[Request] =
    ## The same for a message in the binary format, as a native shell sends it; nothing for bytes that aren't one.
    var r = reader(msg, len)
    let m = r.getMsg
    if m.isSome: c.update(m.get) else: @[]
