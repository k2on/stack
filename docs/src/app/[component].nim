import ui
import ../examples

proc staticParams*(): seq[string] =
  ## A page for each of ui's primitives, at /name.
  for p in primitives: result.add p.name

proc page*(component: string): View {.plain.} =
  ## The primitive's doc and examples, each drawn live (see examples); plain, as it shows views made there.
  primitive(component).view
