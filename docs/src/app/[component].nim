import std/[sequtils, strutils]
import data, ui
import ../examples

schema "docs":
  language: string  ## the language the code is shown in; the picker sets it
  ## Which code the examples show: nim, html or swift. The picker on the page sets it.

proc staticParams*(): seq[string] =
  ## A page for each of ui's primitives, at /name.
  for p in primitives: result.add p.name

proc page*(db: Db, component: string): View =
  ## The primitive's name and doc, then each example's code in monospace, one text of its lines, in the language the
  ## picker chooses, and the view it makes (see examples).
  let p = primitive(component)
  let shown = db.latest(language, "nim")
  vstack(alignment = leading,
    text(p.name).font(title),
    text(p.doc),
    picker("Code", language, shown, option("nim", "Nim"), option("html", "HTML"), option("swift", "SwiftUI")).fixedSize(),
    for e in p.examples:
      vstack(alignment = leading,
        text(e.lines(shown).map(codeLine).join("\n")).fontDesign(monospaced),
        example(e.id)))
  .navigationTitle(p.name)
