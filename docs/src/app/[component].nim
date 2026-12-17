import std/[sequtils, strutils]
import data, ui
import ../examples

schema "docs":
  language: string  ## the language the code is shown in; the picker sets it
  ## Which code the examples show: nim, html or swift. The picker on the page sets it.
  device: string    ## whose picture of an example shows, for another platform's code; the picker under it sets it

const native = when defined(appleCore): "swift" else: "html"
  ## The code of the platform the docs are drawn on, whose examples they draw themselves.

proc staticParams*(): seq[string] =
  ## A page for each of ui's primitives, at /name.
  for p in primitives: result.add p.name

proc page*(db: Db, component: string): View =
  ## The primitive's name and doc, then, as shadcn's docs show a component, each example in a box of its own, all
  ## boxes the same shape, and its code in the language the picker above them chooses, under it. In the box the
  ## example is drawn here, centered, for Nim and this platform's code, and for another platform's is that
  ## platform's picture of its box, with a picker under the box of the devices there are pictures from. The box
  ## has an identifier, for CI to take its picture by (see FactServer), so every picture is the same shape.
  let p = primitive(component)
  let shown = db.latest(language, "nim")
  let chosen = db.latest(device, "mac")
  vstack(alignment = leading,
    text(p.name).font(title),
    text(p.doc),
    picker("Code", language, shown, option("nim", "Nim"), option("html", "HTML"), option("swift", "SwiftUI")).fixedSize(),
    for e in p.examples:
      vstack(alignment = leading,
        vstack(
          if shown in ["nim", native] or pictures(e.id).len == 0:
            example(e.id).padding()
          else:
            image(picture(e.id, chosen).source, "The example as " & picture(e.id, chosen).name & " draws it"))
        .frame(maxWidth = infinity, maxHeight = infinity)
        .aspectRatio(2, 1)
        .accessibilityIdentifier("example-" & e.id),
        if shown notin ["nim", native] and pictures(e.id).len > 1:
          picker("Device", device, picture(e.id, chosen).device,
            for d in pictures(e.id): option(d.device, d.name)).pickerStyle(segmented).fixedSize(),
        text(e.lines(shown).map(codeLine).join("\n")).fontDesign(monospaced)
          .padding()
          .frame(maxWidth = infinity, alignment = leading)))
  .navigationTitle(p.name)
