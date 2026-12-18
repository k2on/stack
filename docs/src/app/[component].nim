import std/strutils
import data, ui
import ../examples

schema "docs":
  language: string  ## the language the code is shown in; the picker sets it
  ## Which code the examples show: nim, html or swift. The picker on the page sets it.
  device: string    ## whose screenshot of an example shows, for another platform's code; the picker under it sets it


proc staticParams*(): seq[string] =
  ## A page for each of ui's primitives, at /name.
  for p in primitives: result.add p.name

proc page*(db: Db, component: string): View =
  ## The primitive's name and doc, then, as shadcn's docs show a component, each example in a box of its own, all
  ## boxes the same shape, and its code in the language the picker above them chooses, under it, on a faint tint,
  ## as shadcn's, a line between them and around both. In the box the
  ## example is drawn here, centered, for Nim and this platform's code, and for another platform's is that
  ## platform's screenshot of its box, filling it, cropped from the top (a phone's window is taller than 2:1); a
  ## windowed example's is always a screenshot, of its window (see windowed). The example drawn here is marked for
  ## its screenshot to be taken (see the screenshot package), so every screenshot is the box's shape. Under a
  ## screenshot of a platform with more than one device (Apple's: a Mac, an iPhone) is a picker of them.
  let p = primitive(component)
  let shown = db.latest(language, "nim")
  let chosen = db.latest(device, "")
  vstack(alignment = leading,
    text(p.name).font(title),
    text(p.doc),
    picker("Code", language, shown, option("nim", "Nim"),
           for p in platforms: option(p.language, p.languageName)).fixedSize(),
    for e in p.examples:
      vstack(alignment = leading,
        if shown in ["nim", here.language] and not windowed(p.name):
          vstack(example(e.id).padding())
            .frame(maxWidth = infinity, maxHeight = infinity)
            .aspectRatio(2, 1)
            .clipped()
            .screenshot(e.id)
        else:
          image(screenshot(e.id, shown, chosen).source, "The example as drawn on " & screenshot(e.id, shown, chosen).name,
                contentMode = fill, alignment = top)
            .frame(maxWidth = infinity, maxHeight = infinity)
            .aspectRatio(2, 1)
            .clipped(),
        if shown != "nim" and screenshots(e.id, shown).len > 1 and (shown != here.language or windowed(p.name)):
          picker("Device", device, screenshot(e.id, shown, chosen).device,
            for d in screenshots(e.id, shown): option(d.device, d.name)).pickerStyle(segmented).fixedSize(),
        codeBlock(e.lines(shown).join("\n"), shown)
          .padding()
          .frame(maxWidth = infinity, alignment = leading)
          .background(primary, 4)
          .border(top))
      .border())
  .navigationTitle(p.name)
