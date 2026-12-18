import ui
import ../examples

proc staticParams*(): seq[string] =
  ## A page for each example that is a window's whole view (see windowed), at /window-<its id>.
  for p in primitives:
    if windowed(p.name):
      for e in p.examples: result.add "window-" & e.id

proc page*(window: string): View =
  ## The example alone, as a window's whole view, without the docs' sidebar around it (see the layout), so a split
  ## view's is the only one: its window's screenshot (see the screenshot package) is what the example's box on its
  ## primitive's page shows, with the app at /, so its sidebar's row for / is chosen, and the pointer over its row
  ## for /picker, if it has one, as where a reader's mouse rests (and how a row looks hovered, in a theme that
  ## styles it).
  example(window["window-".len .. ^1]).screenshot(path = "/", pointer = "/picker")
