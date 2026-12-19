## .foregroundStyle(color): the content's color, Material's for the role: a Text's color, an Icon's tint, or for
## everything inside, LocalContentColor.
import ../kotlin

proc kotlin*(props: Props): Applied =
  let role = props.prop("color", ".primary")
  inherited("color", if role.literal != "": colorRole(role.literal) else: fromModel(role, "a color"))
