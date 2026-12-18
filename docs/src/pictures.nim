## Pictures of the docs' examples on each device of a platform, for the site's pages (see .github/workflows): the
## platform's driver builds and starts the app, and platform/pictures takes them, as shots this makes of the docs'
## pages, with the router's facts. The examples' list is the docs build's (main.nim): a line each, its page and its
## id, and "window" for one that is a window's whole view, its page the example alone.
##
## For each example, <id>@2x.png is its box, the view identified example-<id>, 2:1, on its page, its detail alone (a
## sidebar beside it, on a wide screen, can throw a shadow over the box's edge); a window example's is the whole
## window, its split view's sidebar shown, a phone's tall screen cropped to a band on what is drawn. screen.png is
## the app as it starts, at /, its sidebar shown.
##
##   nim r docs/src/pictures.nim apple <Swift package> <folder> <work folder> <derived data>
##   nim r docs/src/pictures.nim web <site folder> <folder> <chrome>
##
## STACK_PICTURES_PORT is the first device's fact server's port (8775), the next device's the next.
import std/[os, strutils]
import platform/pictures
import platform_apple, platform_apple/driver
import platform_web, platform_web/driver

proc shots(examples: string): seq[Shot] =
  result.add Shot(name: "screen", facts: @[("router/location", "/"), ("router/sidebarVisibility", "all")])
  for line in readFile(examples).splitLines:
    let parts = line.splitWhitespace
    if parts.len < 2: continue
    let (page, id) = (parts[0], parts[1])
    result.add:
      if parts.len > 2 and parts[2] == "window":
        Shot(name: id, fit: band, facts: @[("router/location", page), ("router/compactColumn", "sidebar"),
                                            ("router/sidebarVisibility", "all")])
      else:
        Shot(name: id, identifier: "example-" & id, fit: middle,
             facts: @[("router/location", page), ("router/compactColumn", "detail"),
                      ("router/sidebarVisibility", "detailOnly")])

let args = commandLineParams()
if args.len < 4: quit "usage: pictures apple <package> <folder> <work> <derived data> | web <site> <folder> <chrome>"
let port = parseInt(getEnv("STACK_PICTURES_PORT", "8775"))
let missing =
  case args[0]
  of "apple":
    if args.len < 5: quit "usage: pictures apple <package> <folder> <work> <derived data>"
    let o = AppleOptions(package: absolutePath(args[1]), work: absolutePath(args[3]),
                                 derivedData: absolutePath(args[4]), bundle: "dev.stack.docs.ci", name: "Stack")
    createDir(o.work)
    takePictures(apple, appleDriver(o), shots(args[1] / "examples.txt"), args[2], port)
  of "web":
    let o = WebOptions(site: absolutePath(args[1]), chrome: args[3])
    takePictures(web, webDriver(o), shots("build" / "examples.txt"), args[2], port, appearances = @["light"])  # the site isn't dark yet
  else: quit "no platform " & args[0]
if missing > 0: quit $missing & " pictures not taken"
