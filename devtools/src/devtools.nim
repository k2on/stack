## The Stack Explorer panel's logic: a replica of the inspected page's fact log, shown as a table.
## Build into the extension:
##   nim js -d:release -o:devtools/extension/app.js devtools/src/devtools.nim
## panel.js calls devtools.receive, devtools.pull and devtools.reset, which return strings.
import std/options
import data, ui, ui_platform_web

var replica: Replica

proc view(db: Db): View =
  var rows: seq[View]
  rows.add text($db.datoms.len & " facts")
  for i, d in db.datoms:
    rows.add hstack(text("#" & $i), text(" · "), text($d.e), text(" · "), text(d.a), text(" · "), text($d.v))
  vstack(rows)

const css = "<style>" & $stylesheet() & "</style>"

proc html(): string = css & html(view(replica.db))

proc receive(message: cstring): cstring =
  ## Applies a message from the app and returns the panel's HTML.
  let m = decode($message)
  if m.isSome: replica = replica.receive(m.get)
  cstring(html())

proc pull(): cstring =
  ## The message that asks the app for its whole log.
  cstring(encode(data.pull()))

proc reset(): cstring =
  ## Forgets the log, e.g. when the inspected page navigates away.
  replica = Replica()
  cstring(html())

{.emit: "globalThis.devtools = { receive: `receive`, pull: `pull`, reset: `reset` };".}
