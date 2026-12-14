import ui
import ../examples

proc staticParams*(): seq[string] =
  ## A page for each of ui's primitives, at /name.
  for p in primitives: result.add p.name

proc page*(component: string): View =
  ## The primitive's name and doc, then each example's code in monospace and the view it makes (see examples).
  let p = primitive(component)
  vstack(
    text(p.name).font(title),
    text(p.doc),
    for e in p.examples:
      vstack(
        vstack(for line in e.code: text(codeLine(line))).fontDesign(monospaced),
        example(e.id)))
