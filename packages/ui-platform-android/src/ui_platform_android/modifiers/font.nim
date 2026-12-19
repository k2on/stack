## .font(style): the text's style, the nearest of Material's type scale to the text style: a Text's style, or for
## everything inside, ProvideTextStyle.
import ../kotlin

proc kotlin*(props: Props): Applied =
  let style = props.prop("style", ".body")
  inherited("style", if style.literal != "": textStyle(style.literal) else: fromModel(style, "a font"))
