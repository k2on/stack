## The core: the app's data, its updates, and what it asks its shell to do.
import std/options
import log, sync, binary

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
