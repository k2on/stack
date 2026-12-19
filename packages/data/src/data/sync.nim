## Sync: the patches that copy a log from one peer to another.
import std/options
import log

type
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

