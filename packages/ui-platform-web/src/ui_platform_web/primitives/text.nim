## text(value): the element for its font style, if it has one (largeTitle is <h1>, title <h2>, body <p>, caption
## <small>), else a <span>.
import std/options
import ui
import ../common

proc html*(view: View, render: Render): string =
  let font = view.getModifier("font")
  element(if font.isSome: fontStyle(font.get.prop("style")).tag else: "span", view, escapeHtml(view.prop("value")))
