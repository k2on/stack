## text(value): the element for its font style, if it has one (largeTitle is <h1>, title <h2>, body <p>, caption
## <small>), else a <span>. A line break in the value is a <br>, as SwiftUI's Text breaks the line there.
import std/[options, strutils]
import ui
import ../common

proc html*(view: View, render: Render): string =
  let font = view.getModifier("font")
  element(if font.isSome: fontStyle(font.get.enumOf("style")).tag else: "span", view, escapeHtml(view.textOf("value")).replace("\n", "<br>"))
