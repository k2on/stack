import std/strutils
import ui
import ../examples

proc staticParams*(): seq[string] =
  ## A page for each of ui's primitives, at /name.
  for p in primitives: result.add p.name

proc page*(component: string): View {.plain.} =
  ## The primitive's name and doc, then each example's code in monospace and the view it makes, drawn live. Plain,
  ## not a component, as it shows the views the examples make (see examples).
  let p = primitive(component)
  vstack(
    text(p.name).font(title),
    text(p.doc),
    for e in p.examples:
      vstack(
        vstack(for line in e.code:
                 # keep the code's indentation, which HTML would collapse
                 let indent = line.len - line.strip(trailing = false).len
                 text(" ".repeat(indent) & line.strip(trailing = false))).fontDesign(monospaced),
        e.view()))
