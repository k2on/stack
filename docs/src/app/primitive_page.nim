import std/strutils
import data, ui, app
import platform as appPlatform  # under another name: the schema's platform is the attribute
import ../examples

schema "docs":
  platform: string  ## whose code the examples show, by its language: nim, html, swift or text; the picker sets it


const screenshotBranch {.strdefine.} = "https://raw.githubusercontent.com/k2on/stack/screenshots/"
  ## Where the screenshots of the examples are, a folder for each device: a branch of their own, one commit,
  ## replaced by each run of the Apple workflow, with the web's.
  ## -d:screenshotBranch=<URL> takes them from elsewhere, as a preview of screenshots not yet pushed.
const screenshot26Branch {.strdefine.} = screenshotBranch.replace("/screenshots/", "/screenshots-26/")
  ## macOS 26's and iOS 26's (the devices mac-26 and iphone-26), a branch of their own, pushed by the Apple
  ## workflow's job on a Mac that has them; with -d:screenshotBranch, the same place as the others'.
const screenshotAndroidBranch {.strdefine.} = screenshotBranch.replace("/screenshots/", "/screenshots-android/")
  ## Android's (the devices phone and tablet), a branch of their own, pushed by the Apple workflow's Android job; with
  ## -d:screenshotBranch, the same place as the others'.

proc device(language: string): Attribute[string] = attributeNamed[string]("docs/device-" & language)
  ## Whose screenshot of an example shows, for a platform's code, by its language: the device picker under it sets
  ## it. Each platform's is its own, so its picker is the only one that sets it, which a page without JavaScript
  ## switches as it does any (see router_platform_web's switches).

type ExampleScreenshot = tuple[device, name, source, dark: string, compact: bool]
  ## A screenshot of an example as a device draws it: the device's id and name, and the image's source, in light
  ## and in dark mode; whether the device is a phone's size.

proc platformFor(language: string): Platform =
  ## The app's platform whose code is in the language; for Nim, the one these docs are drawn on.
  for p in platforms():
    if p.language == language: return p
  current()

proc screenshots(id, language: string): seq[ExampleScreenshot] =
  ## The screenshots of the example on each device of the platform whose code is shown, or for Nim this one's: its
  ## box's, named by its id, or a windowed one's window's, named after its page, /window-<id> (see the screenshot
  ## package).
  let p = platformFor(language)
  let name = if windowed(id[0 ..< id.rfind('-')]): "window-" & id else: id
  for d in p.devices:
    let branch = if p.id == "android": screenshotAndroidBranch
                 elif d.id.endsWith("-26"): screenshot26Branch
                 else: screenshotBranch
    let at = branch & d.id & "/" & name
    result.add (d.id, d.name, at & "@2x.png", at & "-dark@2x.png", d.compact)

proc screenshot(id, language, device: string): ExampleScreenshot =
  ## The device's screenshot of the example, for the language's platform; for another platform's device, its
  ## device of the same size (a phone's for a phone's); or the first there is.
  let all = screenshots(id, language)
  for s in all:
    if s.device == device: return s
  for p in platforms():
    for d in p.devices:
      if d.id == device:
        for s in all:
          if s.compact == d.compact: return s
  if all.len > 0: all[0] else: ("", "", "", "", false)

type
  PlatformOption* = object
    ## A platform whose code the examples can show, as the picker above them lists it.
    language*, name*, systemImage*: string
  DeviceOption* = object
    ## A device whose screenshot an example's box can show, as the picker under it lists it.
    device*, name*: string
  ExampleBox* = object
    ## An example's box and its code: the example drawn here, or a screenshot of it, the picker of the screenshot's
    ## devices, and the code, in the language shown.
    drawn*: bool                       ## whether the example is drawn here, rather than a screenshot of it shown
    example*: ExampleModel             ## the example, drawn here
    id*: string                        ## its id, which names its screenshot
    source*, alt*, dark*: string       ## the screenshot shown: its image, in light and dark mode, and its description
    devices*: bool                     ## whether a picker of the screenshot's devices is under it
    deviceAttribute*: string           ## what the picker sets: the language's device
    device*: string                    ## the device whose screenshot shows
    deviceOptions*: seq[DeviceOption]
    code*, language*: string
  PrimitivePageModel* = object
    ## A primitive's page: its name and doc, the platform whose code shows, and its examples.
    name*, doc*: string
    shown*: string                     ## the language of the code the examples show
    platforms*: seq[PlatformOption]
    examples*: seq[ExampleBox]

proc primitivePageModel*(db: Db, component: string): PrimitivePageModel =
  ## The page of the primitive named component, as the data has it: the platform the picker chose, and for it each
  ## example drawn here, for Nim and this platform's code, or else the screenshot of it on the device its picker
  ## chose (see screenshot).
  let p = primitive(component)
  let shown = db.latest(platform, "nim")
  let chosen = db.latest(device(shown), "")
  result = PrimitivePageModel(name: p.name, doc: p.doc, shown: shown)
  for q in platforms():
    result.platforms.add PlatformOption(language: q.language, name: q.name, systemImage: q.systemImage)
  for e in p.examples:
    let s = screenshot(e.id, shown, chosen)
    let all = screenshots(e.id, shown)
    var box = ExampleBox(drawn: shown in ["nim", current().language] and not windowed(p.name),
      example: exampleModel(e.id), id: e.id, source: s.source, alt: "The example as drawn on " & s.name,
      dark: s.dark, devices: shown != "nim" and all.len > 1 and (shown != current().language or windowed(p.name)),
      deviceAttribute: device(shown).name, device: s.device, code: e.lines(shown).join("\n"), language: shown)
    for d in all: box.deviceOptions.add DeviceOption(device: d.device, name: d.name)
    result.examples.add box

proc primitivePage*(m: PrimitivePageModel): View {.component.} =
  ## The primitive's name and doc, then, as shadcn's docs show a component, each example in a box of its own, all
  ## boxes the same shape, and its code in the language the picker above them chooses, under it, on a faint tint,
  ## as shadcn's, a line between them and around both. In the box the
  ## example is drawn here, centered, for Nim and this platform's code, and for another platform's is that
  ## platform's screenshot of its box, filling it, cropped from the top (a phone's window is taller than 2:1); a
  ## windowed example's is always a screenshot, of its window (see windowed). The example drawn here is marked for
  ## its screenshot to be taken (see the screenshot package), so every screenshot is the box's shape. Under a
  ## screenshot of a platform with more than one device (Apple's: a Mac, an iPhone) is a picker of them.
  vstack(alignment = leading,
    text(m.name).font(title),
    text(m.doc),
    picker("Platform", platform, m.shown, option("nim", "Nim", systemImage = "chevron.left.forwardslash.chevron.right"),
           for p in m.platforms: option(p.language, p.name, systemImage = p.systemImage)).pickerStyle(tabs).labelsHidden(),
    for e in m.examples:
      vstack(alignment = leading,
        if e.drawn:
          vstack(example(e.example).padding())
            .frame(maxWidth = infinity, maxHeight = infinity)
            .aspectRatio(2, 1)
            .clipped()
            .screenshot(e.id)
        else:
          image(e.source, e.alt, contentMode = fill, alignment = top, dark = e.dark)
            .frame(maxWidth = infinity, maxHeight = infinity)
            .aspectRatio(2, 1)
            .clipped(),
        if e.devices:
          picker("Device", e.deviceAttribute, e.device,
            for d in e.deviceOptions: option(d.device, d.name)).pickerStyle(segmented).fixedSize(),
        codeBlock(e.code, e.language)
          .padding()
          .frame(maxWidth = infinity, alignment = leading)
          .background(primary, 4)
          .border(top))
      .border())
  .navigationTitle(m.name)
