## The app's core for the Compose shell, as Apple's is for SwiftUI: the C functions core.h declares, over data's Core,
## with messages and view models in data's binary format, and ui's highlighter for code blocks; core_jni.c, which
## gives them to Kotlin; and the Kotlin that calls them (core.kt), and the fact server (fact_server.kt).
import data
import ui/highlight

const coreHeader* = staticRead("core.h")
  ## The C header.

const coreJni* = staticRead("core_jni.c")
  ## The functions as NimCore's, for Kotlin, over JNI.

const coreSupport* = staticRead("core.kt")
  ## Reader, Msg, NimCore and Core: the only Kotlin that touches the core or its bytes.

const factServer* = staticRead("fact_server.kt")
  ## The server that sends the core facts from outside the app, and takes its screenshots: in a debug build only.

const noFactServer* = "// A release build has no fact server (see the debug build's FactServer.kt).\npackage dev.stack\n\n" &
  "import android.app.Activity\n\n/** Does nothing in a release build. */\nfun Core.serveFacts(activity: Activity) {}\n"
  ## serveFacts in a release build: nothing.

template exportCore*(viewModel: untyped) =
  ## Exports core_update and core_view (see core.h) for a core whose view model is `viewModel`, a proc from the app's
  ## data to the root component's model, and core_highlight, for code blocks.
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
