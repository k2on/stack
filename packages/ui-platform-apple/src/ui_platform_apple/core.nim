## The app's core for the SwiftUI shell, as in Crux: the C functions core.h declares, over data's Core, with
## messages and view models in data's binary format, and ui's highlighter for code blocks; and the Swift that calls
## them (core.swift, and the code block's own).
import data
import ui/highlight

const coreHeader* = staticRead("core.h")
  ## The C header, for the app's bridging header.

const coreSupport* = staticRead("core.swift") & "\n" & staticRead("fact_server.swift")
  ## Reader, Msg and Core: the only Swift that touches the C functions or bytes; and, in a debug build, the server
  ## that sends the core facts from outside the app (fact_server.swift), which the app starts with serveFacts.

template exportCore*(viewModel: untyped) =
  ## Exports core_update and core_view (see core.h) for a core whose view model is `viewModel`, a proc from the app's
  ## data to the root component's model, and core_highlight, for code blocks.
  ## They are exported with default visibility (dynlib), not hidden: Xcode merges a package's C target into one object
  ## first, which would make hidden symbols local, out of the app's reach.
  ## The core is made on the shell's first call, once the app has every part (see app's run), not as the module
  ## loads, so its first view model is drawn from the whole app.
  var appCore: Core[typeof(viewModel(default(Db)))]
  var viewBytes, requestBytes: string
  var started = false
  proc startCore() =
    if started: return
    appCore = initCore(viewModel)
    viewBytes = binary(appCore.view)
    started = true
  proc coreUpdate(msg: pointer, len: csize_t, outLen: ptr csize_t): pointer {.exportc: "core_update", dynlib.} =
    startCore()
    let requests = appCore.update(msg, int(len))
    if requests.renders: viewBytes = binary(appCore.view)
    requestBytes = binary(requests)
    outLen[] = csize_t(requestBytes.len)
    addr requestBytes[0]  # never empty: a list starts with its length
  proc coreView(len: ptr csize_t): pointer {.exportc: "core_view", dynlib.} =
    startCore()
    len[] = csize_t(viewBytes.len)
    if viewBytes.len == 0: nil else: addr viewBytes[0]
  var highlighted: string
  proc coreHighlight(code: pointer, len: csize_t, language: cstring, outLen: ptr csize_t): pointer
      {.exportc: "core_highlight", dynlib.} =
    var text = newString(int(len))
    if len > 0: copyMem(addr text[0], code, int(len))
    highlighted = encoded(highlight(text, $language))
    outLen[] = csize_t(highlighted.len)
    if highlighted.len == 0: nil else: addr highlighted[0]
