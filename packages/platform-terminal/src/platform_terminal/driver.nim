## The terminal's driver: the app in a page, xterm.js in a headless Chrome, as the web's driver shows a site (see
## platform_web's driver), worked over the same protocol as any app (see platform/protocol): the page takes facts
## as the web's does, and tells the browser where a view or a link is on the terminal (window.stackFind). The page
## is built already (app build terminal), so there is nothing to build. It needs Node and Chrome, or another
## Chromium.
##
## Its options, each with a default (an app's platform_terminal gives its own: see terminal):
##   site      the page's folder: build/terminal/web
##   chrome    the browser's executable: google-chrome
import std/tables
import platform
import platform_web/driver

proc terminalDriver*(options: Table[string, string]): Driver =
  var options = options
  if not options.hasKey("site"): options["site"] = "build/terminal/web"
  webDriver(options)
