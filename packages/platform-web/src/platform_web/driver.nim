## The web's driver: a headless Chrome showing a built site, worked over the same protocol as any app (see
## platform/protocol) by browser.mjs, which serves the site's folder itself. The site is built already (app build web),
## so there is nothing to build. It needs Node and Chrome, or another Chromium.
##
## Its options, each with a default (an app's platform_web gives its own: see web):
##   site      the site's folder: build/web
##   chrome    the browser's executable: google-chrome
import std/[os, osproc, tables]
import platform

const script = currentSourcePath().parentDir / "browser.mjs"

proc webDriver*(options: Table[string, string]): Driver =
  let site = absolutePath(options.getOrDefault("site", "build/web"))
  let chrome = options.getOrDefault("chrome", "google-chrome")
  var bridge: Process
  result.build = proc (d: Device) = discard
  result.launch = proc (d: Device, port: int) =
    bridge = startProcess("node", args = [script, chrome, site, $port, $d.size.width, $d.size.height],
                          options = {poUsePath, poParentStreams})
  result.stop = proc (d: Device) =
    if bridge != nil:
      bridge.terminate()
      discard bridge.waitForExit()
      bridge.close()
      bridge = nil
