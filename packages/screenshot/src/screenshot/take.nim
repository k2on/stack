## Taking screenshots of an app on each of a platform's devices, the same way on every platform: the platform's
## driver builds and starts the app, and for each screenshot the app is sent its facts and draws them itself (see
## platform/protocol). What the facts are, and so what a screenshot shows, is the caller's: nothing here knows any
## app's attributes (screenshot finds an app's in its pages).
##
## Into the folder, for each device, in <device id>/, with -<appearance> after the name in any but light:
## <name>@2x.png, the view or the whole window as drawn, at 2 pixels to a point (one drawn at another scale, as a
## Mac's at its screen's, is resized, with ImageMagick: magick, or convert in its version 6).
import std/[os, osproc]
import platform, platform/protocol
export protocol.Fact

type Screenshot* = object
  name*: string          ## its file's
  identifier*: string    ## the view it is of, by its identifier; "" for the whole window
  facts*: seq[Fact]      ## sent first, as one message

proc size(png: string): tuple[width, height: int] =
  ## From the PNG's header: its width and height, big-endian, at bytes 16 and 20.
  proc at(i: int): int = (ord(png[i]) shl 24) or (ord(png[i + 1]) shl 16) or (ord(png[i + 2]) shl 8) or ord(png[i + 3])
  if png.len < 24: (0, 0) else: (at(16), at(20))

proc atTwo(file: string, image: Image) =
  ## The image into the file, at 2 pixels to a point.
  writeFile(file, image.png)
  if image.scale != 2:
    let (w, h) = size(image.png)
    let tool = if findExe("magick") != "": "magick" else: "convert"
    let (output, code) = execCmdEx(quoteShellCommand([tool, file, "-resize",
      $(w * 2 div image.scale) & "x" & $(h * 2 div image.scale) & "!", file]))
    if code != 0: raise newException(OSError, tool & " failed: " & output)

proc take*(app: App, screenshots: openArray[Screenshot], folder, suffix: string): int =
  ## The screenshots, from the running app, into the folder; how many it found no view for.
  createDir(folder)
  for s in screenshots:
    let image = app.screenshot(s.identifier, s.facts)
    if image.png == "":
      echo "no screenshot of ", s.name, suffix
      inc result
      continue
    (folder / s.name & suffix & "@2x.png").atTwo(image)
    let (w, h) = size(image.png)
    echo s.name, suffix, " (", (if s.identifier == "": "window" else: s.identifier), " drawn ", w, "x", h,
         " at ", image.scale, "x)"

proc take*(p: Platform, driver: Driver, screenshots: openArray[Screenshot], folder: string, port = 8775,
           appearances = @["light", "dark"], build = true): int =
  ## On each of the platform's devices, built and started by the driver, its app's fact server on port, the next
  ## device's on the next port: each screenshot in each appearance, into folder/<device id>; how many it found no
  ## view for.
  for i, device in p.devices:
    echo "On ", device.name
    if build: driver.build(device)
    driver.launch(device, port + i)  # a port each, so the last app's, closing, is never in the way
    try:
      let app = app(port + i)
      app.waitFor()
      for appearance in appearances:
        app.appearance(appearance)
        result += app.take(screenshots, folder / device.id, if appearance == "light": "" else: "-" & appearance)
    finally:
      driver.stop(device)
