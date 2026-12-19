## The fact log: an append-only list of (entity, attribute, value) facts, the patches that copy it from one peer to
## another, and their wire format.
##
## An app runs on it the Elm way, as in Crux: the log is the model, a Msg says what happened, update applies it, and
## views read the latest facts. A Core holds the log for a platform's shell (data/core). Every
## package's messages are the same kind of thing, the facts they record:
##
##   schema "router":
##     location: string                                     # an Attribute[string], stored as router/location
##   proc navigate*(to: string): Msg = location.msg(to)     # a message
##   db = db.update(navigate("/text"))                      # the update
##   db.latest(location, "/")                               # what a view reads
##
## Each part is a module of its own, and none needs the ones after it:
##
##   data/log         the facts, the Db, and Msg, the facts a message records
##   data/attributes  typed attributes, declared with `schema`, and reading and writing them
##   data/sync        patches that copy a log from one peer to another
##   data/wire        those messages as text
##   data/binary      the binary format a native shell reads and writes
##   data/core        the app's core, for a platform's shell
import data/[log, attributes, sync, wire, binary, core]
export log, attributes, sync, wire, binary, core
