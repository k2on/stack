## text(value): the element for its font style, if it has one (largeTitle is <h1>, title <h2>, body <p>, caption
## <small>), else a <span>.
import std/options
import ui
import ../[common, attributes]

proc textHtml*(view: View, render: Render): Option[string] =
  if view.kind != "text": return none(string)
  let font = view.getModifier("font")
  let tag = if font.isSome: fontStyle(font.get.prop("style")).tag else: "span"
  some("<" & tag & attributes(view) & ">" & escapeHtml(view.prop("value")) & "</" & tag & ">")
