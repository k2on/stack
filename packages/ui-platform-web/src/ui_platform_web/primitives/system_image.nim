## systemImage(systemName, label): an inline <svg> of the symbol (see symbols), as tall as the text's capitals and
## a little more, as an SF Symbol is, in the text's color; an img to a screen reader named by the label, or hidden
## from it without one. Nothing for a name the web doesn't draw.
import ui
import ../common, ../symbols

proc html*(view: View, render: Render): string =
  let label = view.textOf("label")
  let a11y = if label == "": " aria-hidden=\"true\"" else: " role=\"img\" aria-label=\"" & escapeAttribute(label) & "\""
  svg(view.textOf("systemName"), attributes(view, "systemImage") & a11y)

proc css*(): Css = @[("", @["height: 1em", "width: auto", "flex: none", "vertical-align: -0.125em", "overflow: visible"])]
