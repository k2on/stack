## Pictures of an app on each of a platform's devices, the same way on every platform: the driver builds and starts
## the app, and for each shot the app is sent its facts and draws them itself (see platform/protocol). What the facts
## are, and so what a shot shows, is the caller's: nothing here knows any app's attributes (the docs' pictures
## of their examples are shots of pages, with the router's facts: docs/src/pictures.nim).
##
## Into the folder, for each device, in <device id>/, with -<appearance> after the name in any but light:
##   <name>@2x.png        the shot, at 2 pixels to a point (a picture drawn at another scale, as a Mac's at its
##                        screen's, is resized), fitted as the shot asks: as drawn; its middle, 2:1; or 2:1, a
##                        screen taller than that (a phone's) cropped to a band centered on what is drawn.
##   full/<name>.png      the whole window or screen as the shot was taken, as drawn
## Pictures are cropped and resized with ImageMagick (magick, or convert in its version 6), only when they need it.
import std/[os, osproc, strutils]
import ../platform, protocol, driver
export protocol.Fact

type
  Fit* = enum
    asDrawn  ## the picture as it is
    middle   ## its middle, 2:1, as wide as it is
    band     ## 2:1, as wide as it is, centered on what is drawn in it (found by trimming its background)
  Shot* = object
    name*: string          ## its file's
    identifier*: string    ## the view whose picture it is, by its accessibility identifier; "" for the window
    facts*: seq[Fact]      ## sent first, as one message
    fit*: Fit

proc size(png: string): tuple[width, height: int] =
  ## From the PNG's header: its width and height, big-endian, at bytes 16 and 20.
  proc at(i: int): int = (ord(png[i]) shl 24) or (ord(png[i + 1]) shl 16) or (ord(png[i + 2]) shl 8) or ord(png[i + 3])
  if png.len < 24: (0, 0) else: (at(16), at(20))

proc magick(args: varargs[string]): string =
  let tool = if findExe("magick") != "": "magick" else: "convert"
  let (output, code) = execCmdEx(quoteShellCommand(@[tool] & @args))
  if code != 0: raise newException(OSError, tool & " failed: " & output)
  output

proc atTwo(file: string, picture: Picture) =
  ## The picture into the file, at 2 pixels to a point.
  writeFile(file, picture.png)
  if picture.scale != 2:
    let (w, h) = size(picture.png)
    discard magick(file, "-resize", $(w * 2 div picture.scale) & "x" & $(h * 2 div picture.scale) & "!", file)

proc fitted(file: string, fit: Fit) =
  ## The picture 2:1, as wide as it is, as the fit says.
  let (w, h) = size(readFile(file))
  if fit == asDrawn or h == w div 2 or (fit == middle and h < w div 2): return
  var y = (h - w div 2) div 2
  if fit == band:
    let found = magick(file, "-fuzz", "2%", "-trim", "-format", "%Y %h", "info:").replace("+", "").splitWhitespace
    y = clamp(parseInt(found[0]) + parseInt(found[1]) div 2 - w div 4, 0, max(0, h - w div 2))
  discard magick(file, "-crop", $w & "x" & $(w div 2) & "+0+" & $y, "+repage", file)

proc takePictures*(app: App, shots: openArray[Shot], folder, suffix: string): int =
  ## The shots, from the running app, into the folder; how many it found no view for.
  createDir(folder / "full")
  for shot in shots:
    let picture = app.snapshot(shot.identifier, shot.facts)
    if picture.png == "":
      echo "no picture of ", shot.name, suffix
      inc result
      continue
    let file = folder / shot.name & suffix & "@2x.png"
    file.atTwo(picture)
    let full = if shot.identifier == "": picture else: app.snapshot()
    if full.png != "": writeFile(folder / "full" / shot.name & suffix & ".png", full.png)
    file.fitted(shot.fit)
    let (w, h) = size(picture.png)
    echo shot.name, suffix, " (", (if shot.identifier == "": "window" else: shot.identifier), " drawn ", w, "x", h,
         " at ", picture.scale, "x)"

proc takePictures*(p: Platform, driver: Driver, shots: openArray[Shot], folder: string, port = 8775,
                   appearances = @["light", "dark"], build = true): int =
  ## On each of the platform's devices, built and started by the driver, its app's fact server on port, the next
  ## device's on the next port: each shot in each
  ## appearance, into folder/<device id>; how many it found no view for.
  for i, device in p.devices:
    echo "On ", device.name
    if build: driver.build(device)
    driver.launch(device, port + i)  # a port each, so the last app's, closing, is never in the way
    try:
      let app = app(port + i)
      app.waitFor()
      for appearance in appearances:
        app.appearance(appearance)
        result += app.takePictures(shots, folder / device.id, if appearance == "light": "" else: "-" & appearance)
    finally:
      driver.stop(device)
