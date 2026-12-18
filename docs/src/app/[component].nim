import std/strutils
import data, ui
import ../examples

schema "docs":
  language: string  ## the language the code is shown in; the picker sets it
  ## Which code the examples show: nim, html or swift. The picker on the page sets it.
  device: string    ## whose picture of an example shows, for another platform's code; the picker under it sets it


proc staticParams*(): seq[string] =
  ## A page for each of ui's primitives, at /name.
  for p in primitives: result.add p.name

proc page*(db: Db, component: string): View =
  ## The primitive's name and doc, then, as shadcn's docs show a component, each example in a box of its own, all
  ## boxes the same shape, and its code in the language the picker above them chooses, under it, on a faint tint,
  ## as shadcn's, a line between them and around both. In the box the
  ## example is drawn here, centered, for Nim and this platform's code, and for another platform's is that
  ## platform's picture of its box; a windowed example's is always a picture, of its window (see windowed). Under
  ## a picture of a platform with more than one device (Apple's: a Mac, an iPhone) is a picker of them. The box has an identifier, for CI to take its picture by
  ## (see FactServer), so every picture is the same shape.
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
        vstack(
          if shown in ["nim", here.language] and not windowed(p.name):
            example(e.id).padding()
          else:
            image(picture(e.id, shown, chosen).source, "The example as drawn on " & picture(e.id, shown, chosen).name))
        .frame(maxWidth = infinity, maxHeight = infinity)
        .aspectRatio(2, 1)
        .clipped()
        .accessibilityIdentifier("example-" & e.id),
        if shown != "nim" and pictures(e.id, shown).len > 1 and (shown != here.language or windowed(p.name)):
          picker("Device", device, picture(e.id, shown, chosen).device,
            for d in pictures(e.id, shown): option(d.device, d.name)).pickerStyle(segmented).fixedSize(),
        codeBlock(e.lines(shown).join("\n"), shown)
          .padding()
          .frame(maxWidth = infinity, alignment = leading)
          .background(primary, 4)
          .border(top))
      .border())
  .navigationTitle(p.name)
